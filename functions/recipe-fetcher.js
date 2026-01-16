const axios = require("axios");
const cheerio = require("cheerio");
const logger = require("firebase-functions/logger");

const RECIPE_API_BASE =
  "https://dining.unc.edu/wp-content/themes/nmc_dining/ajax-content/recipe.php";

/**
 * Fetch nutrition data for a single recipe from the API
 * @param {string} recipeId - The recipe ID from data-recipe attribute
 * @return {Promise<Object|null>} Parsed nutrition data or null if failed
 */
async function fetchRecipeNutrition(recipeId) {
  if (!recipeId) {
    return null;
  }

  const url = `${RECIPE_API_BASE}?recipe=${recipeId}&hide_allergens=0`;

  try {
    const response = await axios.get(url, {
      timeout: 10000,
      headers: {
        "Accept": "text/html,application/xhtml+xml," +
          "application/xml;q=0.9,*/*;q=0.8",
        "Accept-Language": "en-US,en;q=0.9",
        "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) " +
          "AppleWebKit/537.36 (KHTML, like Gecko) " +
          "Chrome/120.0.0.0 Safari/537.36",
      },
    });

    if (response.status !== 200) {
      logger.warn(
          `Non-200 response for recipe ${recipeId}: ${response.status}`,
      );
      return null;
    }

    return parseRecipeHtml(response.data);
  } catch (error) {
    logger.error(`Error fetching recipe ${recipeId}: ${error.message}`);
    return null;
  }
}

/**
 * Parse the nutrition HTML response from the recipe API
 * @param {string} html - The HTML response from the recipe API
 * @return {Object|null} Parsed nutrition data or null if parsing failed
 */
function parseRecipeHtml(html) {
  if (!html || typeof html !== "string") {
    return null;
  }

  const $ = cheerio.load(html);
  const nutritionData = {};

  // Parse the nutrition facts table
  $(".nutrition-facts-table tr").each((i, row) => {
    const $row = $(row);
    const thElements = $row.find("th");
    const tdElements = $row.find("td");

    let label = "";
    let value = "";

    if (thElements.length > 0) {
      // Pattern: <th>Label</th><td>Value</td> or <th>Label Value</th>
      const thText = thElements.first().text().trim();
      if (tdElements.length > 0) {
        label = thText;
        value = tdElements.last().text().trim();
      } else {
        // All in one th element, try to split
        const match = thText.match(/(.+?)\s+(\d+.*)/);
        if (match) {
          label = match[1].trim();
          value = match[2].trim();
        } else {
          label = thText;
        }
      }
    } else if (tdElements.length >= 2) {
      // Pattern: <td>Label</td><td>Value</td>
      label = tdElements.first().text().trim();
      value = tdElements.last().text().trim();
    }

    if (label && label.length > 0) {
      // Normalize the label (remove extra whitespace)
      label = label.replace(/\s+/g, " ").trim();
      nutritionData[label] = value;
    }
  });

  // Extract dietary flags from the response
  const dietaryFlags = [];
  const dietarySelector =
    ".dietary-icons span, .dietary-flags span, [class*='dietary'] img";
  $(dietarySelector).each((i, el) => {
    const $el = $(el);
    const alt = $el.attr("alt") || "";
    const title = $el.attr("title") || "";
    const className = $el.attr("class") || "";
    const text = $el.text().trim();

    // Try to extract dietary info from various attributes
    const dietaryInfo = alt || title || text;
    if (dietaryInfo) {
      dietaryFlags.push(dietaryInfo);
    }

    // Also check for common dietary class patterns
    const dietaryClasses = [
      "vegan", "vegetarian", "gluten-free", "halal", "local",
    ];
    for (const flag of dietaryClasses) {
      const flagInClass = className.toLowerCase().includes(flag);
      if (flagInClass && !dietaryFlags.includes(flag)) {
        dietaryFlags.push(flag);
      }
    }
  });

  if (dietaryFlags.length > 0) {
    nutritionData.dietaryFlags = dietaryFlags;
  }

  // Extract serving size if present
  const servingSizeEl = $(".serving-size, [class*='serving']").first();
  const servingSize = servingSizeEl.text().trim();
  if (servingSize) {
    nutritionData.servingSize = servingSize;
  }

  // Check if we got any nutrition data
  if (Object.keys(nutritionData).length === 0) {
    return null;
  }

  return nutritionData;
}

/**
 * Batch fetch nutrition data for multiple items with rate limiting
 * @param {Array<{name: string, recipeId: string}>} items - Items to fetch
 * @param {Object} options - Options for batch fetching
 * @param {number} options.concurrency - Concurrent requests (default: 5)
 * @param {number} options.delayMs - Delay between batches in ms (default: 200)
 * @return {Promise<Map<string, Object>>} Map of recipeId to nutrition data
 */
async function fetchRecipeNutritionBatch(items, options = {}) {
  const {
    concurrency = 5,
    delayMs = 200,
  } = options;

  const results = new Map();
  const itemsToFetch = items.filter((item) => item.recipeId);

  if (itemsToFetch.length === 0) {
    return results;
  }

  logger.info(`Batch fetching nutrition for ${itemsToFetch.length} items ` +
    `(concurrency: ${concurrency})`);

  // Process items in batches
  for (let i = 0; i < itemsToFetch.length; i += concurrency) {
    const batch = itemsToFetch.slice(i, i + concurrency);

    const batchPromises = batch.map(async (item) => {
      try {
        const nutritionData = await fetchRecipeNutrition(item.recipeId);
        if (nutritionData) {
          results.set(item.recipeId, {
            name: item.name,
            nutritionData,
          });
        }
      } catch (error) {
        logger.warn(
            `Failed to fetch nutrition for ${item.name}: ${error.message}`,
        );
      }
    });

    await Promise.all(batchPromises);

    // Add delay between batches to be respectful to the server
    if (i + concurrency < itemsToFetch.length) {
      await new Promise((resolve) => setTimeout(resolve, delayMs));
    }
  }

  logger.info(
      `Batch fetch complete: ${results.size}/${itemsToFetch.length} successful`,
  );
  return results;
}

module.exports = {
  fetchRecipeNutrition,
  fetchRecipeNutritionBatch,
  parseRecipeHtml,
  RECIPE_API_BASE,
};
