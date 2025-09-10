const axios = require("axios");
const cheerio = require("cheerio");
const puppeteer = require("puppeteer");
const admin = require("firebase-admin");
const logger = require("firebase-functions/logger");
const { NutritionCache } = require("./nutrition-cache");

/**
 * Helper function for timing calculations
 * @param {number} start - Start time in milliseconds
 * @param {number} end - End time in milliseconds
 * @return {string} Formatted duration string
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
 * Parses an array of nutrition facts and returns a structured object.
 * @param {string[]} factsArray - The array containing raw nutrition data.
 * @return {Object} The structured nutrition facts.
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
 * @param {string} foodItem - The name of the food item.
 * @param {Object} nutrition - The nutrition facts object.
 * @return {Object} The FoodEntry object.
 */

/**
 * Main function to fetch and process the daily menu
 * @param {string} menuIdentifier - The identifier of the menu to scrape
 * @param {string} date - The date of the menu to scrape
 * @return {Promise<Object>} The processed menu data and food entries
 */
async function fetchDailyMenu(menuIdentifier = "chase", date = "today") {
  const menuUrl = `https://dining.unc.edu/locations/${menuIdentifier}/?date=${date}`;
  const startTime = Date.now();
  const nutritionCache = new NutritionCache();

  // Initialize Firebase Admin if not already done
  if (!admin.apps.length) {
    admin.initializeApp();
  }
  const db = admin.firestore();

  const timings = {
    menuFetch: { start: 0, end: 0 },
    menuParse: { start: 0, end: 0 },
    browserSetup: { start: 0, end: 0 },
    meals: {},
  };

  logger.info("=== Menu Scraping Started ===", {
    url: menuUrl,
    location: menuIdentifier,
    date: date,
  });

  // 1. Fetch the menu HTML
  timings.menuFetch.start = Date.now();
  let menuResponse;
  try {
    logger.info("Fetching menu page...");
    menuResponse = await axios.get(menuUrl, { timeout: 30000 });
    timings.menuFetch.end = Date.now();
    logger.info(
      `Menu page fetched successfully (${formatDuration(
        timings.menuFetch.start,
        timings.menuFetch.end,
      )})`,
    );
  } catch (error) {
    logger.error("Error fetching menu:", error);
    throw error;
  }

  if (menuResponse.status !== 200) {
    throw new Error(`Non-200 response fetching menu: ${menuResponse.status}`);
  }

  const menuHtml = menuResponse.data;

  // 2. Parse the HTML and extract meal times, stations, and food items
  timings.menuParse.start = Date.now();
  logger.info("Extracting menu structure...");
  const $ = cheerio.load(menuHtml);

  const mealTimes = [];
  $("div.c-tabs-nav button div").each((i, el) => {
    const mealText = $(el).text().trim();
    if (mealText) {
      mealTimes.push(mealText);
    }
  });
  logger.info(`Found ${mealTimes.length} meal times: ${mealTimes.join(", ")}`);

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

    logger.info(`${mealName}: ${stationCount} stations, ${itemCount} items`);
    totalItems += itemCount;
  });

  timings.menuParse.end = Date.now();
  logger.info(
    `Menu structure extracted (${formatDuration(
      timings.menuParse.start,
      timings.menuParse.end,
    )})`,
  );

  // 3. Launch Puppeteer to fetch nutrition info
  timings.browserSetup.start = Date.now();
  logger.info("Launching browser for nutrition data...");

  const browser = await puppeteer.launch({
    headless: true,
    timeout: 0,
    slowMo: 0,
    args: [
      "--disable-gpu",
      "--disable-dev-shm-usage",
      "--disable-setuid-sandbox",
      "--no-first-run",
      "--no-sandbox",
      "--no-zygote",
      "--window-size=1280,720",
      "--disable-extensions",
      "--disable-background-timer-throttling",
      "--disable-backgrounding-occluded-windows",
      "--disable-renderer-backgrounding",
      "--memory-pressure-off",
      "--max_old_space_size=4096",
    ],
  });

  let page = await browser.newPage();
  await page.setDefaultTimeout(15000); // 15 second timeout for wait ops
  await page.setDefaultNavigationTimeout(30000); // 30 second nav timeout

  // Configure page for better resource management
  await page.setRequestInterception(true);
  page.on("request", (req) => {
    if (req.resourceType() === "image" || req.resourceType() === "font") {
      req.abort();
    } else {
      req.continue();
    }
  });

  timings.browserSetup.end = Date.now();
  logger.info(
    `Browser launched successfully (${formatDuration(
      timings.browserSetup.start,
      timings.browserSetup.end,
    )})`,
  );

  // Initialize two separate structures: lightweight menu and detailed nutrition
  const menuStructure = {}; // Just item names and structure
  let currentItemCount = 0;
  let nutritionItemsProcessed = 0;
  let pageRefreshCount = 0;

  // Iterate over the menuData structure
  for (const mealName of Object.keys(menuData)) {
    timings.meals[mealName] = {
      start: Date.now(),
      end: 0,
    };
    logger.info(`Processing ${mealName}...`);

    menuStructure[mealName] = {};

    for (const stationName of Object.keys(menuData[mealName])) {
      const items = menuData[mealName][stationName];
      logger.info(`Station: ${stationName} (${items.length} items)`);

      // Store only item names in menu structure
      menuStructure[mealName][stationName] = items;

      for (const foodItem of items) {
        currentItemCount++;

        // Check if nutrition data already exists in cache
        const cachedNutrition = await nutritionCache.get(foodItem);
        if (cachedNutrition) {
          nutritionItemsProcessed++;
          logger.debug(
            `Cache hit for "${foodItem}" ` +
            `(${currentItemCount}/${totalItems})`,
          );
          continue; // Skip scraping if already cached
        }

        logger.info(
          `Processing nutrition for ${mealName}: ` +
          `Item ${currentItemCount}/${totalItems} - ${foodItem}`,
        );

        try {
          // Refresh page every 50 items to prevent memory buildup
          if (currentItemCount % 50 === 0 && currentItemCount > 0) {
            logger.info(`Refreshing page after ${currentItemCount} items`);
            await page.close();
            page = await browser.newPage();
            await page.setDefaultTimeout(15000);
            await page.setDefaultNavigationTimeout(30000);

            await page.setRequestInterception(true);
            page.on("request", (req) => {
              if (req.resourceType() === "image" ||
                req.resourceType() === "font") {
                req.abort();
              } else {
                req.continue();
              }
            });
            pageRefreshCount++;
          }

          // Add retry logic for navigation with exponential backoff
          let navigationSuccessful = false;
          for (let attempt = 1; attempt <= 5; attempt++) {
            try {
              await page.goto(menuUrl, {
                waitUntil: "domcontentloaded",
                timeout: 30000,
              });

              // Wait for page to be fully interactive
              await page.waitForSelector("li.menu-item-li a", { timeout: 10000 });
              navigationSuccessful = true;
              break;
            } catch (navError) {
              logger.warn(
                `Navigation attempt ${attempt} failed for "${foodItem}": ` +
                `${navError.message}`,
              );
              if (attempt === 5) {
                throw navError;
              }
              // Exponential backoff: 2s, 4s, 8s, 16s
              const waitTime = Math.min(2000 * Math.pow(2, attempt - 1), 16000);
              await new Promise((resolve) => setTimeout(resolve, waitTime));
            }
          }

          if (!navigationSuccessful) {
            throw new Error("Failed to navigate after 5 attempts");
          }

          /* eslint-disable no-undef */
          const nutritionFacts = await page.evaluate(async (selectedItem) => {
            // Helper function to wait for element
            const waitForElement = async (selector, timeout = 8000) => {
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

            // Wait for nutrition slider to appear and be populated
            const slider = await waitForElement("#nutrition-slider");
            if (!slider) return null;

            // Additional wait for nutrition facts table to be populated
            const nutritionTable = await waitForElement(
              ".nutrition-facts-table tr",
            );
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
          /* eslint-enable no-undef */

          if (nutritionFacts && nutritionFacts.length > 0) {
            const nutritionMap = parseNutritionFacts(nutritionFacts);
            await nutritionCache.set(foodItem, nutritionMap);
            nutritionItemsProcessed++;
            logger.info(`Cached nutrition data for "${foodItem}"`);
          } else {
            logger.warn(`No nutrition info found for "${foodItem}"`);
          }
        } catch (error) {
          logger.error(
            `Error processing nutrition for "${foodItem}": ${error.message}`,
          );
        }

        // Enhanced cleanup to prevent memory buildup
        try {
          await page.evaluate(() => {
            // Clear any open modals/sliders and clean up DOM
            /* eslint-disable-next-line no-undef */
            const slider = document.querySelector("#nutrition-slider");
            if (slider) {
              slider.style.display = "none";
              slider.innerHTML = "";
            }

            // Force garbage collection in the page context
            // eslint-disable-next-line no-undef
            if (typeof window !== "undefined" && window.gc) {
              // eslint-disable-next-line no-undef
              window.gc();
            }
          });
        } catch (cleanupError) {
          // Ignore cleanup errors
          logger.debug(
            `Cleanup error for "${foodItem}": ${cleanupError.message}`,
          );
        }

        // Progressive delay - longer delays for more items processed
        const baseDelay = 500;
        const additionalDelay = Math.floor(currentItemCount / 100) * 200;
        const totalDelay = Math.min(baseDelay + additionalDelay, 2000);
        await new Promise((resolve) => setTimeout(resolve, totalDelay));
      }
    }

    timings.meals[mealName].end = Date.now();
    logger.info(
      `${mealName} completed (${formatDuration(
        timings.meals[mealName].start,
        timings.meals[mealName].end,
      )})`,
    );
  }

  await browser.close();
  logger.info("Browser closed successfully");

  // Create the final result object with lightweight menu structure
  const result = {
    location: menuIdentifier,
    menuDate: date,
    menuStructure: menuStructure, // Only item names and structure
    updatedAt: new Date().toISOString(),
    scrapingStats: {
      totalItems: currentItemCount,
      nutritionItemsProcessed: nutritionItemsProcessed,
      successRate: ((currentItemCount / totalItems) * 100).toFixed(1),
    },
  };

  // Store in Firestore
  try {
    const docId = `${menuIdentifier}_${date}`;
    await db.collection("menuData").doc(docId).set(result);
    logger.info(`Menu data stored in Firestore with ID: ${docId}`);
  } catch (error) {
    logger.error("Error storing menu data in Firestore:", error);
  }

  const endTime = Date.now();
  const cacheStats = nutritionCache.getStats();
  const cacheSize = await nutritionCache.getCacheSize();

  logger.info("=== Summary ===", {
    totalMeals: Object.keys(menuStructure).length,
    totalFoodEntries: currentItemCount,
    nutritionItemsProcessed: nutritionItemsProcessed,
    pageRefreshCount: pageRefreshCount,
    cacheHitRate: cacheStats.hitRate,
    cacheSize: cacheSize,
    successRate: `${((currentItemCount / totalItems) * 100).toFixed(1)}%`,
    totalExecutionTime: formatDuration(startTime, endTime),
  });

  return result;
}

module.exports = { fetchDailyMenu };
