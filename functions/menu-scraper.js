const axios = require("axios");
const cheerio = require("cheerio");
const admin = require("firebase-admin");
const logger = require("firebase-functions/logger");
const {NutritionCache} = require("./nutrition-cache");
const {fetchRecipeNutritionBatch} = require("./recipe-fetcher");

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
 * Parses mealtime text to extract name and time range
 * @param {string} mealText - The full mealtime text
 * @return {Object} Object with name, startTime, and endTime
 */
function parseMealtime(mealText) {
  // Match pattern: Name (startTime-endTime) or Name (startTime - endTime)
  const match = mealText.match(/^(.+?)\s*\(([^-]+)\s*-\s*([^)]+)\)$/);

  if (match) {
    const name = match[1].trim();
    const startTime = match[2].trim();
    const endTime = match[3].trim();

    return {
      name: name,
      startTime: startTime,
      endTime: endTime,
      originalText: mealText,
    };
  }

  // If no time pattern is found, return the original text as name
  return {
    name: mealText.trim(),
    startTime: null,
    endTime: null,
    originalText: mealText,
  };
}

/**
 * Main function to fetch and process the daily menu
 * @param {string} menuIdentifier - The identifier of the menu to scrape
 * @param {string} date - The date of the menu to scrape
 * @return {Promise<Object>} The processed menu data and food entries
 */
async function fetchDailyMenu(menuIdentifier = "chase", date = "today") {
  // Convert "today" to actual date format
  let actualDate = date;
  if (date === "today") {
    const today = new Date();
    actualDate = today.toISOString().split("T")[0]; // YYYY-MM-DD format
  }

  const menuUrl = `https://dining.unc.edu/locations/${menuIdentifier}/?date=${date}`;
  const startTime = Date.now();
  const nutritionCache = new NutritionCache();

  // Initialize Firebase Admin if not already done
  if (!admin.apps.length) {
    admin.initializeApp();
  }
  const db = admin.firestore();

  const timings = {
    menuFetch: {start: 0, end: 0},
    menuParse: {start: 0, end: 0},
    apiFetch: {start: 0, end: 0},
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
    menuResponse = await axios.get(menuUrl, {timeout: 30000});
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
      const parsedMeal = parseMealtime(mealText);
      mealTimes.push(parsedMeal);
    }
  });
  logger.info(`Found ${mealTimes.length} meal times:
    ${mealTimes.map((m) => m.name).join(", ")}`);

  // Maps station names to an array of food items with recipe IDs
  const menuData = {};
  const mealSections = $("div.c-tab");
  let totalItems = 0;

  mealTimes.forEach((mealInfo, i) => {
    menuData[mealInfo.name] = {
      startTime: mealInfo.startTime,
      endTime: mealInfo.endTime,
      originalText: mealInfo.originalText,
      stations: {},
    };
    const mealSection = $(mealSections[i]);
    let stationCount = 0;
    let itemCount = 0;

    mealSection.find("div.menu-station").each((j, station) => {
      let stationName = $(station).find("button.toggle-menu-station-data");
      stationName = stationName.text().trim();
      const items = [];
      $(station).find("li.menu-item-li a").each((k, item) => {
        const $item = $(item);
        const text = $item.text().trim();
        const recipeId = $item.attr("data-recipe") || null;
        if (text) {
          items.push({name: text, recipeId});
        }
      });
      if (items.length > 0) {
        menuData[mealInfo.name].stations[stationName] = items;
        stationCount++;
        itemCount += items.length;
      }
    });

    logger.info(`${mealInfo.name}:
      ${stationCount} stations, ${itemCount} items`);
    totalItems += itemCount;
  });

  timings.menuParse.end = Date.now();
  logger.info(
      `Menu structure extracted (${formatDuration(
          timings.menuParse.start,
          timings.menuParse.end,
      )})`,
  );

  // 3. Fetch nutrition data via direct API calls
  timings.apiFetch.start = Date.now();
  logger.info("Fetching nutrition data via API...");

  // Build menu structure and collect items needing nutrition data
  const menuStructure = {};
  let currentItemCount = 0;
  let nutritionItemsProcessed = 0;
  let cacheHits = 0;
  const itemsToFetch = [];

  // First pass: build menu structure and identify items needing fetch
  for (const mealName of Object.keys(menuData)) {
    timings.meals[mealName] = {start: Date.now(), end: 0};
    logger.info(`Processing ${mealName}...`);

    menuStructure[mealName] = {
      startTime: menuData[mealName].startTime,
      endTime: menuData[mealName].endTime,
      originalText: menuData[mealName].originalText,
      stations: {},
    };

    for (const stationName of Object.keys(menuData[mealName].stations)) {
      const items = menuData[mealName].stations[stationName];
      // Store item names in menu structure
      menuStructure[mealName].stations[stationName] = items.map((i) => i.name);

      for (const item of items) {
        currentItemCount++;

        // Skip items without recipe ID
        if (!item.recipeId) {
          logger.debug(`Skipping "${item.name}" - no recipe ID`);
          continue;
        }

        // Check cache by recipe ID first, then by food name
        let cachedNutrition = await nutritionCache.getByRecipeId(item.recipeId);
        if (!cachedNutrition) {
          cachedNutrition = await nutritionCache.get(item.name);
        }

        if (cachedNutrition) {
          cacheHits++;
          nutritionItemsProcessed++;
          logger.debug(
              `Cache hit for "${item.name}" ` +
              `(${currentItemCount}/${totalItems})`,
          );
        } else {
          // Add to fetch list
          itemsToFetch.push(item);
        }
      }
    }

    timings.meals[mealName].end = Date.now();
  }

  logger.info(
      `Cache check complete: ${cacheHits} hits, ` +
      `${itemsToFetch.length} items to fetch`,
  );

  // Batch fetch nutrition data for items not in cache
  if (itemsToFetch.length > 0) {
    logger.info(
        `Fetching nutrition for ${itemsToFetch.length} items via API...`,
    );

    const fetchResults = await fetchRecipeNutritionBatch(itemsToFetch, {
      concurrency: 5,
      delayMs: 200,
    });

    // Cache the fetched nutrition data
    for (const [recipeId, data] of fetchResults) {
      try {
        await nutritionCache.setWithRecipeId(
            data.name,
            recipeId,
            data.nutritionData,
        );
        nutritionItemsProcessed++;
        logger.debug(
            `Cached nutrition for "${data.name}" (recipe: ${recipeId})`,
        );
      } catch (error) {
        logger.warn(
            `Failed to cache nutrition for "${data.name}": ` +
            `${error.message}`,
        );
      }
    }

    logger.info(
        `API fetch complete: ${fetchResults.size}/` +
        `${itemsToFetch.length} successful`,
    );
  }

  timings.apiFetch.end = Date.now();
  logger.info(
      `Nutrition fetch completed (${formatDuration(
          timings.apiFetch.start,
          timings.apiFetch.end,
      )})`,
  );

  // Create the final result object with lightweight menu structure
  const result = {
    location: menuIdentifier,
    menuDate: actualDate,
    menuStructure: menuStructure,
    updatedAt: new Date().toISOString(),
    scrapingStats: {
      totalItems: currentItemCount,
      nutritionItemsProcessed: nutritionItemsProcessed,
      cacheHits: cacheHits,
      apiFetches: itemsToFetch.length,
      successRate: totalItems > 0 ?
        ((nutritionItemsProcessed / totalItems) * 100).toFixed(1) : "0",
    },
  };

  // Store in Firestore with new structure: menuData/{location}/{date}
  try {
    await db
        .collection("menuData")
        .doc(menuIdentifier)
        .collection("dates")
        .doc(actualDate)
        .set(result);
    logger.info(
        `Menu data stored in Firestore at: ` +
      `menuData/${menuIdentifier}/dates/${actualDate}`,
    );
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
    cacheHits: cacheHits,
    apiFetches: itemsToFetch.length,
    cacheHitRate: cacheStats.hitRate,
    cacheSize: cacheSize,
    successRate: `${totalItems > 0 ?
      ((nutritionItemsProcessed / totalItems) * 100).toFixed(1) : 0}%`,
    totalExecutionTime: formatDuration(startTime, endTime),
  });

  return result;
}

module.exports = {fetchDailyMenu};
