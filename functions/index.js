// index.js

const functions = require("firebase-functions");
const axios = require("axios");
const cheerio = require("cheerio");
const puppeteer = require("puppeteer");
const {writeFileSync, readFileSync, existsSync} = require("fs");
const path = require("path");

/**
 * Helper function for formatting duration.
 */
function formatDuration(start, end) {
  const duration = end - start;
  const seconds = Math.floor((duration / 1000) % 60);
  const minutes = Math.floor((duration / (1000 * 60)) % 60);
  const hours = Math.floor(duration / (1000 * 60 * 60));

  const parts = [];
  if (hours > 0) parts.push(`${hours}h`);
  if (minutes > 0) parts.push(`${minutes}m`);
  parts.push(`${seconds}s`);

  return parts.join(" ");
}

/**
 * Parses an array of nutrition facts strings and returns a structured object.
 * @param {string[]} factsArray
 * @return {Object}
 */
function parseNutritionFacts(factsArray) {
  const nutrition = {};
  factsArray.forEach((entry) => {
    const match = entry.match(/(.+?)\s+(\d+.*)/);
    if (match) {
      const nutrient = match[1].trim();
      const value = match[2].trim();
      nutrition[nutrient] = value;
    }
  });
  return nutrition;
}

/**
 * Create a FoodEntry object.
 * @param {string} foodItem
 * @param {Object} nutrition
 * @return {Object}
 */
function createFoodEntry(foodItem, nutrition) {
  return {
    foodItem,
    servingSize: nutrition["Amount Per Serving"] || "",
    calories: parseFloat(nutrition["Calories"]) || 0,
    protein: parseFloat(nutrition["Protein"]) || 0,
    carbs: parseFloat(nutrition["Carbs"]) || 0,
    fat: parseFloat(nutrition["Fat"]) || 0,
    saturatedFat: parseFloat(nutrition["Saturated Fat"]) || 0,
    transFat: parseFloat(nutrition["Trans Fat"]) || 0,
    cholesterol: parseFloat(nutrition["Cholesterol"]) || 0,
    fiber: parseFloat(nutrition["Fiber"]) || 0,
    sugar: parseFloat(nutrition["Sugar"]) || 0,
    calcium: parseFloat(nutrition["Calcium"]) || 0,
    iron: parseFloat(nutrition["Iron"]) || 0,
    potassium: parseFloat(nutrition["Potassium"]) || 0,
    vitaminD: parseFloat(nutrition["Vitamin D"]) || 0,
    sodium: parseFloat(nutrition["Sodium"]) || 0,
  };
}

/**
 * NutritionCache implementation using the local filesystem.
 * Note: The file system in Cloud Functions is ephemeral.
 */
class NutritionCache {
  constructor(cachePath = path.join(__dirname, "nutrition-cache.json")) {
    this.cachePath = cachePath;
    this.cache = this.loadCache();
    this.hits = 0;
    this.misses = 0;
  }

  loadCache() {
    try {
      if (existsSync(this.cachePath)) {
        const data = readFileSync(this.cachePath, "utf8");
        return JSON.parse(data);
      }
    } catch (error) {
      console.warn("⚠️ Failed to load cache:", error.message);
    }
    return {};
  }

  saveCache() {
    try {
      writeFileSync(this.cachePath, JSON.stringify(this.cache, null, 2));
    } catch (error) {
      console.warn("⚠️ Failed to save cache:", error.message);
    }
  }

  get(foodItem) {
    const key = this.normalizeKey(foodItem);
    const cached = this.cache[key];
    if (cached) {
      this.hits++;
      return cached;
    }
    this.misses++;
    return null;
  }

  set(foodItem, nutritionData) {
    this.cache[this.normalizeKey(foodItem)] = nutritionData;
    this.saveCache();
  }

  normalizeKey(foodItem) {
    return foodItem.toLowerCase().trim();
  }

  getStats() {
    const total = this.hits + this.misses;
    const hitRate = total > 0 ? (this.hits / total * 100).toFixed(1) : 0;
    return {
      hits: this.hits,
      misses: this.misses,
      total,
      hitRate: `${hitRate}%`,
      cacheSize: Object.keys(this.cache).length,
    };
  }
}

/**
 * Main function to fetch and process the daily menu.
 * @param {string} menuIdentifier - e.g. "chase"
 * @param {string} date - e.g. "today"
 * @param {string|null} outputPath - Optional file path to save the results; in Cloud Functions you may pass null.
 * @return {Promise<Object>} The processed menu data.
 */
async function fetchDailyMenu(menuIdentifier = "chase", date = "today", outputPath = null) {
  const menuUrl = `https://dining.unc.edu/locations/${menuIdentifier}/?date=${date}`;
  const startTime = Date.now();
  const nutritionCache = new NutritionCache();
  const timings = {
    menuFetch: {start: 0, end: 0},
    menuParse: {start: 0, end: 0},
    browserSetup: {start: 0, end: 0},
    meals: {},
  };

  console.log("\n=== Menu Scraping Started ===");
  console.log(`Time: ${new Date().toLocaleString()}`);
  console.log(`URL: ${menuUrl}\n`);

  // 1. Fetch the menu HTML
  timings.menuFetch.start = Date.now();
  let menuResponse;
  try {
    console.log("🌐 Fetching menu page...");
    menuResponse = await axios.get(menuUrl);
    timings.menuFetch.end = Date.now();
    console.log(`✅ Menu page fetched successfully (${formatDuration(timings.menuFetch.start, timings.menuFetch.end)})`);
  } catch (error) {
    console.error("❌ Error fetching menu:", error.message);
    throw error;
  }

  if (menuResponse.status !== 200) {
    throw new Error(`❌ Non-200 response fetching menu: ${menuResponse.status}`);
  }

  const menuHtml = menuResponse.data;

  // 2. Parse the HTML and extract meal times, stations, and food items
  timings.menuParse.start = Date.now();
  console.log("\n📋 Extracting menu structure...");
  const $ = cheerio.load(menuHtml);

  const mealTimes = [];
  $("div.c-tabs-nav button div").each((i, el) => {
    const mealText = $(el).text().trim();
    if (mealText) {
      mealTimes.push(mealText);
    }
  });
  console.log(`Found ${mealTimes.length} meal times: ${mealTimes.join(", ")}`);

  // Maps station names to an array of food items
  const menuData = {};
  const mealSections = $("div.c-tab");
  let totalItems = 0;

  mealTimes.forEach((mealName, i) => {
    menuData[mealName] = {};
    const mealSection = $(mealSections[i]);
    let stationCount = 0;
    let itemCount = 0;

    mealSection.find("div.menu-station").each((j, station) => {
      let stationName = $(station).find("button.toggle-menu-station-data");
      stationName = stationName.text().trim();
      const items = [];
      $(station).find("li.menu-item-li a").each((k, item) => {
        const text = $(item).text().trim();
        if (text) items.push(text);
      });
      if (items.length > 0) {
        menuData[mealName][stationName] = items;
        stationCount++;
        itemCount += items.length;
      }
    });

    console.log(`📍 ${mealName}: ${stationCount} stations, ${itemCount} items`);
    totalItems += itemCount;
  });

  timings.menuParse.end = Date.now();
  console.log(`Menu structure extracted (${formatDuration(timings.menuParse.start, timings.menuParse.end)})`);

  // 3. Launch Puppeteer to fetch nutrition info
  timings.browserSetup.start = Date.now();
  console.log("\n🤖 Launching browser for nutrition data...");
  const browser = await puppeteer.launch({
    headless: true,
    args: ["--no-sandbox", "--disable-setuid-sandbox", "--disable-dev-shm-usage"],
  });
  const page = await browser.newPage();
  page.setDefaultTimeout(5000); // 5 second timeout for wait operations
  timings.browserSetup.end = Date.now();
  console.log(`✅ Browser launched successfully (${formatDuration(timings.browserSetup.start, timings.browserSetup.end)})`);

  // Initialize the structure for food entries
  const foodEntries = {};
  let currentItemCount = 0;
  let cachedItemCount = 0;

  for (const mealName of Object.keys(menuData)) {
    timings.meals[mealName] = {start: Date.now(), end: 0};
    console.log(`\n🍽️ Processing ${mealName}...`);
    foodEntries[mealName] = {};

    for (const stationName of Object.keys(menuData[mealName])) {
      const items = menuData[mealName][stationName];
      console.log(`\n📍 Station: ${stationName} (${items.length} items)`);
      foodEntries[mealName][stationName] = [];

      for (const foodItem of items) {
        currentItemCount++;
        // Check cache first
        const cachedNutrition = nutritionCache.get(foodItem);
        if (cachedNutrition) {
          cachedItemCount++;
          console.log(`📥 Cache hit for "${foodItem}" (${currentItemCount}/${totalItems})`);
          foodEntries[mealName][stationName].push(createFoodEntry(foodItem, cachedNutrition));
          continue;
        }

        console.log(`Processing ${mealName}: Item ${currentItemCount}/${totalItems} - ${foodItem}`);
        try {
          await page.goto(menuUrl, {waitUntil: "networkidle2"});
          const nutritionFacts = await page.evaluate(async (selectedItem) => {
            // Helper function to wait for element
            const waitForElement = async (selector, timeout = 5000) => {
              const startTime = Date.now();
              while (Date.now() - startTime < timeout) {
                const element = document.querySelector(selector);
                if (element) return element;
                await new Promise((resolve) => requestAnimationFrame(resolve));
              }
              return null;
            };

            // Find and click the menu item
            const menuItems = document.querySelectorAll("li.menu-item-li a");
            const menuItemsArray = Array.from(menuItems);
            const foundItem = menuItemsArray.find((item) =>
              item.textContent.trim().includes(selectedItem),
            );
            if (!foundItem) return null;
            foundItem.click();

            // Wait for nutrition slider and facts table to appear
            const slider = await waitForElement("#nutrition-slider");
            if (!slider) return null;
            const nutritionTable = await waitForElement(".nutrition-facts-table tr");
            if (!nutritionTable) return null;

            const rows = slider.querySelectorAll(".nutrition-facts-table tr");
            return Array.from(rows).map((row) => {
              const labelEl = row.querySelector("th");
              const valueEl = row.querySelector("td");
              const label = labelEl ? labelEl.textContent.trim() : "";
              const value = valueEl ? valueEl.textContent.trim() : "";
              return label + " " + value;
            });
          }, foodItem);

          if (nutritionFacts) {
            const nutritionMap = parseNutritionFacts(nutritionFacts);
            nutritionCache.set(foodItem, nutritionMap);
            const entry = createFoodEntry(foodItem, nutritionMap);
            foodEntries[mealName][stationName].push(entry);
          } else {
            console.warn(`⚠️  No nutrition info found for "${foodItem}"`);
          }
        } catch (error) {
          console.error(`❌ Error processing "${foodItem}":`, error.message);
        }
      }
    }
    timings.meals[mealName].end = Date.now();
    console.log(`✅ ${mealName} completed (${formatDuration(timings.meals[mealName].start, timings.meals[mealName].end)})`);
  }

  await browser.close();
  console.log("\n✅ Browser closed successfully");

  const result = {
    menuDate: date,
    foodEntries,
    updatedAt: new Date().toISOString(),
  };

  // Optionally write results to a file if outputPath is provided.
  if (outputPath) {
    try {
      writeFileSync(outputPath, JSON.stringify(result, null, 2));
      console.log(`\n💾 Results saved to ${outputPath}`);
    } catch (error) {
      console.error("❌ Error writing to file:", error);
    }
  }

  const endTime = Date.now();
  const cacheStats = nutritionCache.getStats();
  console.log("\n=== Summary ===");
  console.log(`Total meals processed: ${Object.keys(foodEntries).length}`);
  console.log(`Total food entries: ${currentItemCount}`);
  console.log(`Cached entries used: ${cachedItemCount}`);
  console.log(`Cache hit rate: ${cacheStats.hitRate}`);
  console.log(`Cache size: ${cacheStats.cacheSize} items`);
  console.log(`Success rate: ${((currentItemCount / totalItems) * 100).toFixed(1)}%`);
  console.log("\n=== Timing Breakdown ===");
  console.log(`Menu fetch: ${formatDuration(timings.menuFetch.start, timings.menuFetch.end)}`);
  console.log(`Menu parsing: ${formatDuration(timings.menuParse.start, timings.menuParse.end)}`);
  console.log(`Browser setup: ${formatDuration(timings.browserSetup.start, timings.browserSetup.end)}`);
  Object.entries(timings.meals).forEach(([meal, timing]) => {
    console.log(`  ${meal}: ${formatDuration(timing.start, timing.end)}`);
  });
  console.log(`\nTotal execution time: ${formatDuration(startTime, endTime)}`);
  console.log(`Time completed: ${new Date().toLocaleString()}`);
  console.log("=== Menu Scraping Completed ===\n");

  return result;
}

/**
 * Firebase Cloud Function HTTP trigger.
 * It accepts optional query parameters:
 *   - menuIdentifier (default: "chase")
 *   - date (default: "today")
 */
exports.fetchDailyMenu = functions.https.onRequest(async (req, res) => {
  // Allow only GET requests (you can adjust this as needed)
  if (req.method !== "GET") {
    return res.status(405).send("Method Not Allowed");
  }

  const menuIdentifier = req.query.menuIdentifier || "chase";
  const date = req.query.date || "today";

  try {
    // Pass null for outputPath since we do not need to write a file in Cloud Functions.
    const result = await fetchDailyMenu(menuIdentifier, date, null);
    return res.status(200).json(result);
  } catch (error) {
    console.error("❌ Fatal error:", error);
    return res.status(500).send(error.toString());
  }
});
