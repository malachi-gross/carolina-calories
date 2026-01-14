const axios = require("axios");
const cheerio = require("cheerio");
const puppeteer = require("puppeteer");
const admin = require("firebase-admin");
const logger = require("firebase-functions/logger");
const {NutritionCache} = require("./nutrition-cache");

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
    browserSetup: {start: 0, end: 0},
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

  // Maps station names to an array of food items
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
        const text = $(item).text().trim();
        if (text) items.push(text);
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

  // 3. Launch Puppeteer to fetch nutrition info
  timings.browserSetup.start = Date.now();
  logger.info("Launching browser for nutrition data...");

  const browser = await puppeteer.launch({
    headless: "new", // Use new headless mode which is less detectable
    timeout: 0,
    slowMo: 100, // Add slight delay to appear more human-like
    args: [
      "--disable-gpu",
      "--disable-dev-shm-usage",
      "--disable-setuid-sandbox",
      "--no-first-run",
      "--no-sandbox",
      "--no-zygote",
      "--window-size=1920,1080", // More common screen size
      "--disable-extensions",
      "--disable-background-timer-throttling",
      "--disable-backgrounding-occluded-windows",
      "--disable-renderer-backgrounding",
      "--memory-pressure-off",
      "--max_old_space_size=4096",
      // Anti-detection flags
      "--disable-blink-features=AutomationControlled",
      "--disable-features=VizDisplayCompositor",
      "--user-agent=Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) " +
        "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
    ],
  });

  let page = await browser.newPage();

  // Set a realistic viewport
  await page.setViewport({width: 1920, height: 1080});

  // Set realistic user agent and other headers
  await page.setUserAgent(
      "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 " +
        "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
  );
  await page.setExtraHTTPHeaders({
    "Accept": "text/html,application/xhtml+xml,application/xml;" +
      "q=0.9,image/webp,image/apng,*/*;q=0.8",
    "Accept-Language": "en-US,en;q=0.9",
    "Accept-Encoding": "gzip, deflate, br",
    "DNT": "1",
    "Connection": "keep-alive",
    "Upgrade-Insecure-Requests": "1",
  });

  // Remove webdriver property
  await page.evaluateOnNewDocument(() => {
    Object.defineProperty(navigator, "webdriver", {
      get: () => undefined,
    });
  });

  await page.setDefaultTimeout(30000); // 30 second timeout for wait ops
  await page.setDefaultNavigationTimeout(60000); // 60 second nav timeout

  // Configure page for better resource management (but less aggressive)
  await page.setRequestInterception(true);
  page.on("request", (req) => {
    // Only block images to save bandwidth, allow everything else
    if (req.resourceType() === "image") {
      req.abort();
    } else {
      req.continue();
    }
  });

  // Navigate to menu page once at the beginning
  logger.info("Initial navigation to menu page...");

  // Add a small delay to appear more human-like
  await new Promise((resolve) => setTimeout(resolve, 2000));

  try {
    await page.goto(menuUrl, {
      waitUntil: "networkidle2", // Wait for network to be mostly idle
      timeout: 60000,
    });
  } catch (gotoError) {
    logger.warn(
        `Initial navigation failed, trying alternative approach: ` +
        `${gotoError.message}`,
    );

    // Try navigating to the main site first, then to the specific page
    try {
      await page.goto("https://dining.unc.edu", {
        waitUntil: "networkidle2",
        timeout: 30000,
      });
      await new Promise((resolve) => setTimeout(resolve, 3000));

      await page.goto(menuUrl, {
        waitUntil: "networkidle2",
        timeout: 60000,
      });
    } catch (alternativeError) {
      logger.error(
          `Alternative navigation also failed: ` +
          `${alternativeError.message}`,
      );
      throw alternativeError;
    }
  }

  // Wait for page to be fully interactive with improved selector detection
  let pageReady = false;

  // Add debug info about page content
  try {
    const pageTitle = await page.title();
    const pageUrl = page.url();
    logger.info(`Page loaded: ${pageTitle} at ${pageUrl}`);

    // Check what's actually on the page
    const bodyContent = await page.evaluate(() => {
      return {
        hasBody: !!document.body,
        bodyClass: document.body?.className || "",
        contentLength: document.body?.innerHTML?.length || 0,
        allButtons: document.querySelectorAll("button").length,
        allLinks: document.querySelectorAll("a").length,
        allDivs: document.querySelectorAll("div").length,
        hasMenu: !!document.querySelector("[class*=\"menu\"]"),
        hasTabs: !!document.querySelector("[class*=\"tab\"]"),
        hasNav: !!document.querySelector("[class*=\"nav\"]"),
      };
    });
    logger.info("Page content analysis:", bodyContent);
  } catch (debugError) {
    logger.warn("Debug info collection failed:", debugError.message);
  }

  // Updated selectors based on modern web patterns
  const initialSelectors = [
    // Try original selectors first
    "div.c-tabs-nav button",
    "li.menu-item-li a",
    ".menu-item-li a",
    // Try more generic selectors
    "[class*='tab'] button",
    "[class*='menu'] a",
    "button[class*='tab']",
    "a[class*='menu']",
    // Very generic fallbacks
    "button",
    "a",
  ];

  for (const selector of initialSelectors) {
    try {
      await page.waitForSelector(selector, {timeout: 5000});
      pageReady = true;
      logger.info(`Initial page loaded with selector: ${selector}`);

      // Count how many elements this selector finds
      const count = await page.evaluate((sel) => {
        return document.querySelectorAll(sel).length;
      }, selector);
      logger.info(`Found ${count} elements matching ${selector}`);
      break;
    } catch (e) {
      logger.warn(`Initial selector ${selector} not found: ${e.message}`);
    }
  }

  if (!pageReady) {
    // Final attempt - just check if page has basic content
    try {
      await page.waitForSelector("body", {timeout: 5000});
      const hasContent = await page.evaluate(() => {
        return document.body && document.body.innerHTML.length > 1000;
      });

      if (hasContent) {
        logger.warn(
            "Page loaded but with unexpected structure - continuing anyway",
        );
        pageReady = true;
      }
    } catch (e) {
      // Really can't load the page
    }
  }

  if (!pageReady) {
    // Take a screenshot for debugging if possible
    try {
      await page.screenshot({path: "/tmp/failed-page.png", fullPage: true});
      logger.info("Screenshot saved to /tmp/failed-page.png");
    } catch (screenshotError) {
      logger.warn("Could not take screenshot:", screenshotError.message);
    }

    // Dump HTML content for debugging
    try {
      const htmlContent = await page.content();
      const fs = require("fs");
      fs.writeFileSync("/tmp/failed-page.html", htmlContent);
      logger.info("HTML content saved to /tmp/failed-page.html");

      // Log a snippet of the HTML to see what we got
      const snippet = htmlContent.substring(0, 1000);
      logger.info("Page HTML snippet:", snippet);
    } catch (htmlError) {
      logger.warn("Could not save HTML content:", htmlError.message);
    }

    throw new Error("Initial page load failed - menu page not accessible");
  }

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

    menuStructure[mealName] = {
      startTime: menuData[mealName].startTime,
      endTime: menuData[mealName].endTime,
      originalText: menuData[mealName].originalText,
      stations: {},
    };

    for (const stationName of Object.keys(menuData[mealName].stations)) {
      const items = menuData[mealName].stations[stationName];
      logger.info(`Station: ${stationName} (${items.length} items)`);

      // Store only item names in menu structure
      menuStructure[mealName].stations[stationName] = items;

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
          // Refresh page every 100 items to prevent memory buildup
          if (currentItemCount % 100 === 0 && currentItemCount > 0) {
            logger.info(`Refreshing page after ${currentItemCount} items`);
            await page.close();
            page = await browser.newPage();
            await page.setDefaultTimeout(30000);
            await page.setDefaultNavigationTimeout(60000);

            await page.setRequestInterception(true);
            page.on("request", (req) => {
              if (req.resourceType() === "image" ||
                req.resourceType() === "font") {
                req.abort();
              } else {
                req.continue();
              }
            });

            // Re-navigate to menu page after refresh
            await page.goto(menuUrl, {
              waitUntil: "domcontentloaded",
              timeout: 60000,
            });

            // Wait for page readiness after refresh
            let refreshPageReady = false;
            const refreshSelectors = [
              "div.c-tabs-nav button",
              "li.menu-item-li a",
              ".menu-item-li a",
              "[class*='tab'] button",
              "[class*='menu'] a",
              "button",
              "a",
            ];

            for (const selector of refreshSelectors) {
              try {
                await page.waitForSelector(selector, {timeout: 5000});
                refreshPageReady = true;
                logger.info(
                    `Page refresh successful with selector: ${selector}`,
                );
                break;
              } catch (e) {
                // Try next selector
              }
            }

            // Final fallback - just check if body exists and has content
            if (!refreshPageReady) {
              try {
                await page.waitForSelector("body", {timeout: 5000});
                const hasContent = await page.evaluate(() => {
                  return document.body && document.body.innerHTML.length > 1000;
                });
                if (hasContent) {
                  refreshPageReady = true;
                  logger.warn("Page refresh: basic content detected");
                }
              } catch (e) {
                // Still failed
              }
            }

            if (!refreshPageReady) {
              logger.warn(
                  "Page refresh failed - continuing with " +
                    "degraded functionality",
              );
              // Don't throw error, just continue with warning
            }

            pageRefreshCount++;
          }

          /* eslint-disable no-undef */
          const nutritionFacts = await page.evaluate(
              async (selectedItem, currentMealName) => {
              // Helper function to wait for element with longer timeouts
                const waitForElement = async (selector, timeout = 15000) => {
                  const startTime = Date.now();
                  while (Date.now() - startTime < timeout) {
                    const element = document.querySelector(selector);
                    if (element) return element;
                    await new Promise((resolve) =>
                      requestAnimationFrame(resolve),
                    );
                  }
                  return null;
                };

                // First, ensure we're on the correct meal tab
                const mealTabs = document.querySelectorAll(
                    "div.c-tabs-nav button",
                );
                let targetTab = null;

                for (const tab of mealTabs) {
                  const tabText = tab.textContent.trim();
                  if (tabText.includes(currentMealName)) {
                    targetTab = tab;
                    break;
                  }
                }

                if (targetTab) {
                  targetTab.click();
                  // Wait longer for tab content to load in cloud
                  // environment
                  await new Promise((resolve) => setTimeout(resolve, 2000));
                }

                // Wait for menu items with specific focus on
                // nutrition-enabled items
                let menuItems = [];

                // First, try to find items specifically with nutrition data
                const nutritionSelectors = [
                  "a.show-nutrition",
                  "li.menu-item-li a.show-nutrition",
                  ".menu-item-li a.show-nutrition",
                  "[class*='menu-item'] a.show-nutrition",
                ];

                console.log(
                    `Looking for nutrition-enabled menu items for meal: ` +
                    `${currentMealName}`,
                );

                for (const selector of nutritionSelectors) {
                  await waitForElement(selector, 5000);
                  const foundElements = document.querySelectorAll(
                      selector,
                  );
                  console.log(
                      `Nutrition selector "${selector}" found ` +
                      `${foundElements.length} items`,
                  );

                  if (foundElements.length > 0) {
                  // Filter to only items with data-recipe
                  // (nutrition data available)
                    const nutritionItems = Array.from(foundElements)
                        .filter((item) => {
                          const hasRecipeData =
                            item.hasAttribute("data-recipe");
                          const text = item.textContent.trim();
                          console.log(
                              `Item "${text}": has data-recipe=` +
                          `${hasRecipeData}, recipe-id=` +
                          `${item.getAttribute("data-recipe")}`,
                          );
                          return hasRecipeData && text.length > 0;
                        });

                    if (nutritionItems.length > 0) {
                      menuItems = nutritionItems;
                      console.log(
                          `Found ${menuItems.length} nutrition-enabled ` +
                          `menu items`,
                      );
                      break;
                    }
                  }
                }

                // Fallback to general menu items if no
                // nutrition-specific ones found
                if (menuItems.length === 0) {
                  console.log(
                      "No nutrition-enabled items found, falling back to " +
                      "general menu items",
                  );
                  const fallbackSelectors = [
                    "li.menu-item-li a",
                    ".menu-item-li a",
                    "[class*='menu-item'] a",
                    "li a",
                  ];

                  for (const selector of fallbackSelectors) {
                    await waitForElement(selector, 5000);
                    const foundElements = document.querySelectorAll(
                        selector,
                    );
                    console.log(
                        `Fallback selector "${selector}" found ` +
                        `${foundElements.length} items`,
                    );

                    if (foundElements.length > 0) {
                    // Filter out navigation and unwanted links
                      const filteredItems = Array.from(foundElements)
                          .filter((item) => {
                            const text = item.textContent.trim();
                            const href = item.href || "";
                            return text.length > 0 &&
                        text.length < 100 &&
                        !href.includes("location") &&
                        !href.includes("menu-plan") &&
                        !text.toLowerCase().includes("home") &&
                        !text.toLowerCase().includes("about") &&
                        !text.toLowerCase().includes("contact");
                          });

                      if (filteredItems.length > 0) {
                        menuItems = filteredItems;
                        console.log(
                            `After filtering, found ${menuItems.length} ` +
                            `potential food items`,
                        );
                        break;
                      }
                    }
                  }
                }

                if (menuItems.length === 0) {
                  console.log(
                      `No menu items found with any selector for meal: ` +
                        `${currentMealName}`,
                  );
                  return null;
                }

                // Find and click the specific menu item
                const menuItemsArray = Array.from(menuItems);
                const foundItem = menuItemsArray.find((item) =>
                  item.textContent.trim().includes(selectedItem),
                );
                if (!foundItem) {
                  console.log(
                      `Food item "${selectedItem}" not found in ` +
                        `${menuItems.length} available items`,
                  );
                  return null;
                }

                console.log(`Clicking on menu item: "${selectedItem}"`);

                // Scroll the item into view and ensure it's clickable
                foundItem.scrollIntoView({
                  behavior: "smooth",
                  block: "center",
                });
                await new Promise((resolve) => setTimeout(resolve, 1000));

                // Try clicking with different methods for better
                // reliability
                let clickSuccessful = false;
                const clickMethods = [
                  () => foundItem.click(),
                  () => foundItem.dispatchEvent(
                      new MouseEvent("click", {bubbles: true}),
                  ),
                  () => foundItem.dispatchEvent(
                      new MouseEvent("mousedown", {bubbles: true}),
                  ) &&
                  foundItem.dispatchEvent(
                      new MouseEvent("mouseup", {bubbles: true}),
                  ) &&
                  foundItem.dispatchEvent(
                      new MouseEvent("click", {bubbles: true}),
                  ),
                ];

                for (let i = 0; i < clickMethods.length; i++) {
                  try {
                    console.log(
                        `Attempting click method ${i + 1} for ` +
                        `"${selectedItem}"`,
                    );
                    clickMethods[i]();

                    // Wait a bit and check if modal started appearing
                    await new Promise((resolve) => setTimeout(resolve, 2000));

                    const quickCheck = document.querySelector(
                        "#nutrition-slider",
                    );
                    if (quickCheck) {
                      console.log(
                          `Click method ${i + 1} succeeded - modal detected`,
                      );
                      clickSuccessful = true;
                      break;
                    }
                  } catch (error) {
                    console.log(
                        `Click method ${i + 1} failed: ${error.message}`,
                    );
                  }
                }

                if (!clickSuccessful) {
                  console.log(
                      `All click methods failed for "${selectedItem}"`,
                  );
                }

                // Wait for nutrition modal/slider to appear with
                // enhanced detection
                let nutritionContainer = null;
                const modalSelectors = [
                  "#nutrition-slider",
                  "[id*='nutrition']",
                  "[class*='nutrition'][role='dialog']",
                  "[class*='modal']",
                  "[class*='popup']",
                ];

                console.log("Waiting for nutrition modal to appear...");

                // Give more time for modal to appear and be
                // populated
                for (let attempt = 0; attempt < 3; attempt++) {
                  console.log(
                      `Modal detection attempt ${attempt + 1}`,
                  );

                  for (const selector of modalSelectors) {
                    nutritionContainer = await waitForElement(
                        selector,
                        8000,
                    );
                    if (nutritionContainer) {
                      console.log(
                          `Found nutrition container with selector: ` +
                          `${selector}`,
                      );

                      // Make sure modal has content, not just the
                      // container
                      const hasContent =
                        nutritionContainer.innerHTML.length > 100;
                      console.log(
                          `Modal has content: ${hasContent} ` +
                          `(${nutritionContainer.innerHTML.length} chars)`,
                      );

                      if (hasContent) {
                        break;
                      } else {
                        console.log(
                            "Modal found but appears empty, waiting longer...",
                        );
                        await new Promise((resolve) =>
                          setTimeout(resolve, 3000),
                        );
                      }
                    }
                  }

                  if (
                    nutritionContainer &&
                    nutritionContainer.innerHTML.length > 100
                  ) {
                    break;
                  }

                  if (attempt < 2) {
                    console.log("Modal not ready, retrying...");
                    await new Promise((resolve) =>
                      setTimeout(resolve, 2000),
                    );
                  }
                }

                if (!nutritionContainer) {
                  console.log(
                      "No nutrition modal found after all attempts",
                  );
                  return null;
                }

                console.log("Nutrition modal found and ready");

                // Wait specifically for nutrition facts table to be
                // populated
                console.log("Looking for nutrition facts table...");
                let nutritionTable = null;
                const tableSelectors = [
                  ".nutrition-facts-table",
                  "table.nutrition-facts-table",
                  "[class*='nutrition-facts']",
                  "[class*='nutrition'] table",
                  "table",
                ];

                for (const selector of tableSelectors) {
                  nutritionTable = await waitForElement(selector, 5000);
                  if (nutritionTable) {
                    console.log(
                        `Found nutrition table with selector: ${selector}`,
                    );

                    // Check if table has actual data rows
                    const rows = nutritionTable.querySelectorAll("tr");
                    console.log(`Table has ${rows.length} rows`);

                    if (rows.length > 1) {
                      // More than just header
                      break;
                    } else {
                      console.log(
                          "Table found but has no data rows, " +
                          "continuing search...",
                      );
                      nutritionTable = null;
                    }
                  }
                }

                if (!nutritionTable) {
                  console.log("No nutrition table found in modal");
                  // Log modal content for debugging
                  console.log(
                      "Modal content:",
                      nutritionContainer.innerHTML.substring(0, 500),
                  );
                  return null;
                }

                // Extract nutrition data with enhanced parsing
                const rows = nutritionContainer.querySelectorAll(
                    ".nutrition-facts-table tr",
                );
                console.log(
                    `Extracting data from ${rows.length} nutrition table rows`,
                );

                if (rows.length === 0) {
                  console.log("No nutrition data rows found");
                  return null;
                }

                const nutritionData = [];
                Array.from(rows).forEach((row, index) => {
                  try {
                  // Look for nutrition label and value in different
                  // patterns
                    const thElements = row.querySelectorAll("th");
                    const tdElements = row.querySelectorAll("td");

                    let label = "";
                    let value = "";

                    if (thElements.length > 0) {
                    // Pattern: <th>Label Value</th> or
                    // <th>Label</th><td>Value</td>
                      const thText = thElements[0].textContent.trim();
                      if (tdElements.length > 0) {
                        label = thText;
                        value =
                          tdElements[tdElements.length - 1].textContent.trim();
                      } else {
                      // All in one th element, try to split
                        const parts = thText.split(/\s+/);
                        if (parts.length >= 2) {
                          label = parts.slice(0, -1).join(" ");
                          value = parts[parts.length - 1];
                        } else {
                          label = thText;
                        }
                      }
                    } else if (tdElements.length >= 2) {
                    // Pattern: <td>Label</td><td>Value</td>
                      label = tdElements[0].textContent.trim();
                      value =
                        tdElements[tdElements.length - 1].textContent.trim();
                    }

                    if (label && label.length > 0) {
                      const combined = `${label} ${value}`.trim();
                      nutritionData.push(combined);
                      console.log(`Row ${index}: "${combined}"`);
                    }
                  } catch (error) {
                    console.log(`Error parsing row ${index}: ${error.message}`);
                  }
                });

                console.log(
                    `Successfully extracted ${nutritionData.length} ` +
                    `nutrition facts`,
                );
                return nutritionData.filter(
                    (item) => item.trim().length > 0,
                );
              }, foodItem, mealName);
          /* eslint-enable no-undef */

          if (nutritionFacts && nutritionFacts.length > 0) {
            const nutritionMap = parseNutritionFacts(nutritionFacts);
            await nutritionCache.set(foodItem, nutritionMap);
            nutritionItemsProcessed++;
            logger.info(`Cached nutrition data for "${foodItem}"`);
          } else {
            logger.warn(
                `No nutrition info found for "${foodItem}" in meal ` +
              `"${mealName}" - item may not exist or page structure changed`,
            );
          }
        } catch (error) {
          logger.error(
              `Error processing nutrition for "${foodItem}" in meal ` +
            `"${mealName}": ${error.message}`,
          );

          // Enhanced error debugging
          try {
            const debugInfo = await page.evaluate(() => {
              return {
                url: window.location.href,
                title: document.title,
                bodyClass: document.body?.className || "",
                hasNutritionSlider: !!document.querySelector(
                    "#nutrition-slider",
                ),
                hasNutritionElements: document.querySelectorAll(
                    "[class*='nutrition']",
                ).length,
                hasModals: document.querySelectorAll(
                    "[class*='modal']",
                ).length,
                allButtons: document.querySelectorAll("button").length,
                allLinks: document.querySelectorAll("a").length,
                visibleElements: Array.from(
                    document.querySelectorAll("*"),
                )
                    .filter((el) => el.offsetParent !== null).length,
              };
            });
            logger.debug(
                `Debug info for failed item "${foodItem}":`,
                debugInfo,
            );

            // Take a screenshot on error for debugging
            if (currentItemCount <= 5) {
              // Only for first few failures to avoid spam
              try {
                await page.screenshot({
                  path: `/tmp/error-${foodItem.replace(
                      /[^a-zA-Z0-9]/g,
                      "_",
                  )}.png`,
                  fullPage: false,
                });
                logger.info(`Error screenshot saved for ${foodItem}`);
              } catch (screenshotError) {
                logger.debug(
                    `Could not take error screenshot: ` +
                    `${screenshotError.message}`,
                );
              }
            }
          } catch (debugError) {
            logger.debug(
                `Could not collect debug info: ${debugError.message}`,
            );
          }

          logger.debug(`Full error details:`, {
            foodItem,
            mealName,
            currentItemCount,
            totalItems,
            error: error.stack,
          });
        }

        // Enhanced cleanup to prevent memory buildup and close
        // nutrition modals
        try {
          await page.evaluate(() => {
            // Close nutrition slider specifically
            /* eslint-disable-next-line no-undef */
            const closeButton = document.querySelector(
                ".close-nutrition, #nutrition-slider .close, " +
                  "[aria-label*=\"Close\"]",
            );
            if (closeButton) {
              console.log(
                  "Clicking close button for nutrition modal",
              );
              closeButton.click();
            }

            // Hide and clear any remaining modals/sliders
            /* eslint-disable-next-line no-undef */
            const modalSelectors = [
              "#nutrition-slider",
              "[id*='nutrition']",
              "[class*='nutrition'][role='dialog']",
              "[class*='modal']",
              "[class*='popup']",
              ".modal",
              ".popup",
            ];

            modalSelectors.forEach((selector) => {
              const elements = document.querySelectorAll(selector);
              elements.forEach((element) => {
                if (element && element.style) {
                  element.style.display = "none";
                  element.style.visibility = "hidden";
                  element.style.opacity = "0";
                  if (element.remove) {
                    // element.remove(); // Don't remove, just hide
                  }
                }
              });
            });

            // Force garbage collection in the page context
            // eslint-disable-next-line no-undef
            if (typeof window !== "undefined" && window.gc) {
              // eslint-disable-next-line no-undef
              window.gc();
            }
          });

          // Give a moment for modal to close
          await new Promise((resolve) => setTimeout(resolve, 1000));
        } catch (cleanupError) {
          // Ignore cleanup errors
          logger.debug(
              `Cleanup error for "${foodItem}": ${cleanupError.message}`,
          );
        }

        // Progressive delay - longer delays for more items processed,
        // with extra time for modal interactions
        const baseDelay = 2000;
        // Increased base delay for modal interactions
        const additionalDelay = Math.floor(currentItemCount / 25) * 1000;
        // More aggressive scaling
        const totalDelay = Math.min(baseDelay + additionalDelay, 5000);
        // Higher max delay

        console.log(
            `Waiting ${totalDelay}ms before next item ` +
            `(item ${currentItemCount}/${totalItems})`,
        );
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
    menuDate: actualDate,
    menuStructure: menuStructure, // Only item names and structure
    updatedAt: new Date().toISOString(),
    scrapingStats: {
      totalItems: currentItemCount,
      nutritionItemsProcessed: nutritionItemsProcessed,
      successRate: ((currentItemCount / totalItems) * 100).toFixed(1),
    },
  };

  // Store in Firestore with new structure: menuData/{location}/{date}
  try {
    await db
        .collection("menuData")
        .doc(menuIdentifier)
        .collection(menuIdentifier)
        .doc(actualDate)
        .set(result);
    logger.info(
        `Menu data stored in Firestore at: ` +
      `menuData/${menuIdentifier}/${actualDate}`,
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
    pageRefreshCount: pageRefreshCount,
    cacheHitRate: cacheStats.hitRate,
    cacheSize: cacheSize,
    successRate: `${((currentItemCount / totalItems) * 100).toFixed(1)}%`,
    totalExecutionTime: formatDuration(startTime, endTime),
  });

  return result;
}

module.exports = {fetchDailyMenu};
