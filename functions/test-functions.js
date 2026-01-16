const {onCall} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const {fetchDailyMenu} = require("./menu-scraper");

// Simple test function to verify the menu scraper works
exports.testMenuScraper = onCall({
  memory: "1GiB",
  timeoutSeconds: 300,
  maxInstances: 1,
}, async (request) => {
  const {location = "chase", date = "today"} = request.data;

  logger.info(`Testing menu scraper for ${location} on ${date}`);

  try {
    // Test just the first few items to verify functionality
    const result = await fetchDailyMenu(location, date);

    // Return a summary instead of all data to avoid large responses
    const summary = {
      location: result.location,
      menuDate: result.menuDate,
      updatedAt: result.updatedAt,
      scrapingStats: result.scrapingStats,
      mealCount: Object.keys(result.menuStructure).length,
      sampleMeals: Object.keys(result.menuStructure).slice(0, 2),
      totalStations: Object.values(result.menuStructure)
          .reduce((total, meal) => {
            return total + Object.keys(meal).length;
          }, 0),
    };

    // Add a sample of actual food items
    const firstMeal = Object.keys(result.menuStructure)[0];
    if (firstMeal) {
      const firstStation = Object.keys(result.menuStructure[firstMeal])[0];
      if (firstStation) {
        summary.sampleFoodItems = result.menuStructure[firstMeal][firstStation]
            .slice(0, 5)
            .map((item) => ({
              name: item,
            }));
      }
    }

    logger.info(`Test successful for ${location}:`, summary);

    return {
      success: true,
      data: summary,
      message: `Successfully tested menu scraper for ${location}`,
    };
  } catch (error) {
    logger.error(`Test failed for ${location}:`, error);
    return {
      success: false,
      error: error.message,
      message: `Failed to test menu scraper: ${error.message}`,
    };
  }
});
