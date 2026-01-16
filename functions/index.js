const {setGlobalOptions} = require("firebase-functions");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {onCall} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");
const {fetchDailyMenu} = require("./menu-scraper");
const {NutritionCache} = require("./nutrition-cache");

// Import test functions
const {testMenuScraper} = require("./test-functions");

// Initialize Firebase Admin
if (!admin.apps.length) {
  admin.initializeApp();
}

// Set global options for cost control
setGlobalOptions({maxInstances: 10});

// Dining locations to scrape
const DINING_LOCATIONS = [
  "chase",
  "top-of-lenoir",
  "mediterranean-deli",
  "la-farm-bakery-2",
  "the-scoop",
  "bandidos-3",
  "cholanad",
  "mediterranean-deli-2",
  "mccoll-grill",
  "the-corner-cafe",
  "grab-go",
  "italian-pizzeria-iii-2",
  "blue-ram",
  "law-bar",
  "cafe-1789",
  "first-draft-deli",
];

// Scheduled function to scrape menus daily at 2 AM EST
exports.dailyMenuScraper = onSchedule({
  schedule: "0 2 * * *", // 2 AM every day
  timeZone: "America/New_York",
  memory: "1GiB",
  timeoutSeconds: 300, // 5 minutes
  maxInstances: 1,
}, async (event) => {
  logger.info("Starting daily menu scraping job");

  const results = {
    successful: [],
    failed: [],
    startTime: new Date().toISOString(),
  };

  // Scrape each location sequentially to avoid overwhelming the server
  for (const location of DINING_LOCATIONS) {
    try {
      logger.info(`Scraping menu for ${location}`);
      const futureDate = new Date();
      futureDate.setDate(futureDate.geatDate() + 30);
      const dateString = futureDate.toISOString().split("T")[0];
      const result = await fetchDailyMenu(location, dateString);
      results.successful.push({
        location,
        itemCount: result.scrapingStats.totalItems,
        successRate: result.scrapingStats.successRate,
      });
      logger.info(
          `Successfully scraped ${location}: ` +
        `${result.scrapingStats.totalItems} items`,
      );

      // Add delay between locations to be respectful to the server
      await new Promise((resolve) => setTimeout(resolve, 5000));
    } catch (error) {
      logger.error(`Failed to scrape ${location}:`, error);
      results.failed.push({
        location,
        error: error.message,
      });
    }
  }

  // Clean up old cache entries (older than 30 days)
  try {
    const nutritionCache = new NutritionCache();
    const cleanedCount = await nutritionCache.cleanup(30);
    logger.info(`Cleaned up ${cleanedCount} old cache entries`);
  } catch (error) {
    logger.error("Failed to clean up cache:", error);
  }

  // Clean up old menu data (older than 7 days)
  try {
    const db = admin.firestore();
    const sevenDaysAgo = new Date();
    sevenDaysAgo.setDate(sevenDaysAgo.getDate() - 7);

    let totalDeleted = 0;

    // Clean up each location separately
    for (const location of DINING_LOCATIONS) {
      try {
        const oldMenus = await db
            .collection("menuData")
            .doc(location)
            .collection("items")
            .where("updatedAt", "<", sevenDaysAgo.toISOString())
            .get();

        if (!oldMenus.empty) {
          const batch = db.batch();
          oldMenus.forEach((doc) => {
            batch.delete(doc.ref);
          });
          await batch.commit();
          totalDeleted += oldMenus.size;
          logger.info(
              `Cleaned up ${oldMenus.size} old menu documents for ${location}`,
          );
        }
      } catch (locationError) {
        logger.error(
            `Failed to clean up old menu data for ${location}:`,
            locationError,
        );
      }
    }

    if (totalDeleted > 0) {
      logger.info(`Total cleaned up: ${totalDeleted} old menu documents`);
    }
  } catch (error) {
    logger.error("Failed to clean up old menu data:", error);
  }

  results.endTime = new Date().toISOString();
  logger.info("Daily menu scraping job completed", results);

  return results;
});

// Manual refresh function (callable from the app)
exports.refreshMenu = onCall({
  memory: "1GiB",
  timeoutSeconds: 300,
  maxInstances: 3,
}, async (request) => {
  const {location = "chase", date = "today"} = request.data;

  logger.info(`Manual menu refresh requested for ${location} on ${date}`);

  try {
    const result = await fetchDailyMenu(location, date);
    logger.info(`Manual refresh successful for ${location}:`, {
      itemCount: result.scrapingStats.totalItems,
      successRate: result.scrapingStats.successRate,
    });

    return {
      success: true,
      data: result,
      message: `Successfully refreshed menu for ${location}`,
    };
  } catch (error) {
    logger.error(`Manual refresh failed for ${location}:`, error);
    throw new Error(`Failed to refresh menu: ${error.message}`);
  }
});

// Get cached menu data (callable from the app)
exports.getMenu = onCall({
  maxInstances: 10,
}, async (request) => {
  const {location = "chase", date = "today"} = request.data;

  logger.info(`Menu data requested for ${location} on ${date}`);

  try {
    const db = admin.firestore();

    // Convert "today" to actual date format if needed
    let actualDate = date;
    if (date === "today") {
      const today = new Date();
      actualDate = today.toISOString().split("T")[0]; // YYYY-MM-DD format
    }

    // Try to find the menu data for this location and date
    const docRef = db
        .collection("menuData")
        .doc(location)
        .collection("items")
        .doc(actualDate);
    const doc = await docRef.get();

    if (!doc.exists) {
      logger.warn(`No menu data found for ${location} on ${actualDate}`);
      return {
        success: false,
        message: `No menu data available for ${location} on ${actualDate}`,
        data: null,
      };
    }

    const menuData = doc.data();

    logger.info(`Returning cached menu data for ${location}`, {
      docId: doc.id,
      lastUpdated: menuData.updatedAt,
    });

    return {
      success: true,
      data: menuData,
      lastUpdated: menuData.updatedAt,
    };
  } catch (error) {
    logger.error(`Failed to get menu data for ${location}:`, error);
    throw new Error(`Failed to retrieve menu: ${error.message}`);
  }
});

// Health check function
exports.healthCheck = onCall(async () => {
  try {
    const db = admin.firestore();
    const nutritionCache = new NutritionCache();

    // Check database connectivity by checking first location
    await db.collection("menuData").doc("chase")
        .collection("items").limit(1).get();

    // Get cache statistics
    const cacheSize = await nutritionCache.getCacheSize();

    const health = {
      status: "healthy",
      timestamp: new Date().toISOString(),
      services: {
        firestore: "connected",
        nutritionCache: `${cacheSize} entries`,
      },
    };

    logger.info("Health check passed", health);
    return health;
  } catch (error) {
    logger.error("Health check failed:", error);
    throw new Error(`Health check failed: ${error.message}`);
  }
});

// Get nutrition data for specific food item
exports.getNutrition = onCall({
  maxInstances: 10,
}, async (request) => {
  const {foodItem} = request.data;

  if (!foodItem) {
    throw new Error("foodItem parameter is required");
  }

  logger.info(`Nutrition data requested for: ${foodItem}`);

  try {
    const nutritionCache = new NutritionCache();
    const nutritionData = await nutritionCache.get(foodItem);

    if (nutritionData) {
      logger.info(`Returning cached nutrition data for ${foodItem}`);
      return {
        success: true,
        data: nutritionData,
        foodItem: foodItem,
      };
    } else {
      logger.warn(`No nutrition data found for ${foodItem}`);
      return {
        success: false,
        message: `No nutrition data available for ${foodItem}`,
        data: null,
      };
    }
  } catch (error) {
    logger.error(`Failed to get nutrition data for ${foodItem}:`, error);
    throw new Error(`Failed to retrieve nutrition data: ${error.message}`);
  }
});

// Export test function
exports.testMenuScraper = testMenuScraper;
