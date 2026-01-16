const admin = require("firebase-admin");
const logger = require("firebase-functions/logger");

/**
 * Nutrition cache implementation using Firestore
 */
class NutritionCache {
  /**
   * Constructor for NutritionCache
   */
  constructor() {
    if (!admin.apps.length) {
      admin.initializeApp();
    }
    this.db = admin.firestore();
    this.collectionName = "nutritionCache";
    this.hits = 0;
    this.misses = 0;
  }

  /**
   * Get nutrition data from cache
   * @param {string} foodItem - The food item name
   * @return {Promise<Object|null>} Cached nutrition data or null
   */
  async get(foodItem) {
    try {
      const normalizedKey = this.normalizeKey(foodItem);
      const docRef = this.db.collection(this.collectionName).doc(normalizedKey);
      const doc = await docRef.get();

      if (doc.exists) {
        const data = doc.data();
        // Check if cache entry is still valid
        // (not older than 30 days based on lastHit)
        const lastHitDate = data.lastHit ?
          data.lastHit.toDate() :
          (data.createdAt ? data.createdAt.toDate() : new Date(0));
        const thirtyDaysAgo = new Date();
        thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

        if (lastHitDate > thirtyDaysAgo) {
          // Update lastHit timestamp
          try {
            // Check if we're in emulator environment
            const isEmulator = process.env.FUNCTIONS_EMULATOR === "true" ||
              process.env.FIREBASE_CONFIG === undefined;

            if (isEmulator) {
              await docRef.update({lastHit: new Date()});
            } else {
              await docRef.update({
                lastHit: admin.firestore.FieldValue.serverTimestamp(),
              });
            }
          } catch (error) {
            // Log error but don't fail the get operation
            logger.warn(
                `Failed to update lastHit for ${foodItem}: ${error.message}`,
            );
          }
          this.hits++;
          return data.nutritionData;
        } else {
          // Cache entry is stale, delete it
          await docRef.delete();
          logger.info(`Deleted stale cache entry for ${foodItem}`);
        }
      }

      this.misses++;
      return null;
    } catch (error) {
      logger.error(`Error getting cached nutrition for ${foodItem}:`, error);
      this.misses++;
      return null;
    }
  }

  /**
   * Set nutrition data in cache
   * @param {string} foodItem - The food item name
   * @param {Object} nutritionData - The nutrition data to cache
   * @return {Promise<void>}
   */
  async set(foodItem, nutritionData) {
    try {
      const normalizedKey = this.normalizeKey(foodItem);
      const docRef = this.db.collection(this.collectionName).doc(normalizedKey);

      // Check if we're in emulator environment
      const isEmulator = process.env.FUNCTIONS_EMULATOR === "true" ||
        process.env.FIREBASE_CONFIG === undefined;

      if (isEmulator) {
        await docRef.set({
          foodItem: foodItem,
          nutritionData: nutritionData,
          createdAt: new Date(),
          updatedAt: new Date(),
          lastHit: new Date(),
        });
      } else {
        await docRef.set({
          foodItem: foodItem,
          nutritionData: nutritionData,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          lastHit: admin.firestore.FieldValue.serverTimestamp(),
        });
      }

      logger.debug(`Cached nutrition data for ${foodItem}`);
    } catch (error) {
      logger.error(`Error caching nutrition for ${foodItem}:`, error);
    }
  }

  /**
   * Get nutrition data from cache by recipe ID
   * @param {string} recipeId - The recipe ID
   * @return {Promise<Object|null>} Cached nutrition data or null
   */
  async getByRecipeId(recipeId) {
    if (!recipeId) {
      return null;
    }

    try {
      const snapshot = await this.db
          .collection(this.collectionName)
          .where("recipeId", "==", recipeId)
          .limit(1)
          .get();

      if (snapshot.empty) {
        this.misses++;
        return null;
      }

      const doc = snapshot.docs[0];
      const data = doc.data();

      // Check if cache entry is still valid (not older than 30 days)
      const lastHitDate = data.lastHit ?
        data.lastHit.toDate() :
        (data.createdAt ? data.createdAt.toDate() : new Date(0));
      const thirtyDaysAgo = new Date();
      thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

      if (lastHitDate > thirtyDaysAgo) {
        // Update lastHit timestamp
        try {
          const isEmulator = process.env.FUNCTIONS_EMULATOR === "true" ||
            process.env.FIREBASE_CONFIG === undefined;

          if (isEmulator) {
            await doc.ref.update({lastHit: new Date()});
          } else {
            await doc.ref.update({
              lastHit: admin.firestore.FieldValue.serverTimestamp(),
            });
          }
        } catch (error) {
          logger.warn(
              `Failed to update lastHit for recipeId ${recipeId}: ` +
              `${error.message}`,
          );
        }
        this.hits++;
        return data.nutritionData;
      } else {
        // Cache entry is stale, delete it
        await doc.ref.delete();
        logger.info(`Deleted stale cache entry for recipeId ${recipeId}`);
      }

      this.misses++;
      return null;
    } catch (error) {
      logger.error(
          `Error getting cached nutrition for recipeId ${recipeId}:`,
          error,
      );
      this.misses++;
      return null;
    }
  }

  /**
   * Set nutrition data in cache with recipe ID
   * @param {string} foodItem - The food item name
   * @param {string} recipeId - The recipe ID for more reliable lookup
   * @param {Object} nutritionData - The nutrition data to cache
   * @return {Promise<void>}
   */
  async setWithRecipeId(foodItem, recipeId, nutritionData) {
    try {
      const normalizedKey = this.normalizeKey(foodItem);
      const docRef = this.db.collection(this.collectionName).doc(normalizedKey);

      // Check if we're in emulator environment
      const isEmulator = process.env.FUNCTIONS_EMULATOR === "true" ||
        process.env.FIREBASE_CONFIG === undefined;

      const docData = {
        foodItem: foodItem,
        recipeId: recipeId,
        nutritionData: nutritionData,
      };

      if (isEmulator) {
        docData.createdAt = new Date();
        docData.updatedAt = new Date();
        docData.lastHit = new Date();
      } else {
        docData.createdAt = admin.firestore.FieldValue.serverTimestamp();
        docData.updatedAt = admin.firestore.FieldValue.serverTimestamp();
        docData.lastHit = admin.firestore.FieldValue.serverTimestamp();
      }

      await docRef.set(docData);
      logger.debug(
          `Cached nutrition data for ${foodItem} (recipeId: ${recipeId})`,
      );
    } catch (error) {
      logger.error(`Error caching nutrition for ${foodItem}:`, error);
    }
  }

  /**
   * Normalize food item name to Firestore-safe document ID
   * @param {string} foodItem - The food item name
   * @return {string} Normalized key
   */
  normalizeKey(foodItem) {
    // Create a Firestore-safe document ID
    return foodItem
        .toLowerCase()
        .trim()
        .replace(/[/\\[\]#]/g, "_") // Replace problematic characters
        .substring(0, 1500); // Firestore doc ID limit
  }

  /**
   * Get cache statistics
   * @return {Object} Cache hit/miss statistics
   */
  getStats() {
    const total = this.hits + this.misses;
    const hitRate = total > 0 ? (this.hits / total * 100).toFixed(1) : 0;
    return {
      hits: this.hits,
      misses: this.misses,
      total,
      hitRate: `${hitRate}%`,
    };
  }

  /**
   * Get total cache size
   * @return {Promise<number>} Number of cached entries
   */
  async getCacheSize() {
    try {
      const snapshot = await this.db.collection(this.collectionName).get();
      return snapshot.size;
    } catch (error) {
      logger.error("Error getting cache size:", error);
      return 0;
    }
  }

  /**
   * Clean up old cache entries
   * @param {number} daysOld - Age threshold in days
   * @return {Promise<number>} Number of deleted entries
   */
  async cleanup(daysOld = 30) {
    try {
      const cutoffDate = new Date();
      cutoffDate.setDate(cutoffDate.getDate() - daysOld);

      const snapshot = await this.db
          .collection(this.collectionName)
          .where("lastHit", "<", cutoffDate)
          .get();

      const batch = this.db.batch();
      let deleteCount = 0;

      snapshot.forEach((doc) => {
        batch.delete(doc.ref);
        deleteCount++;
      });

      if (deleteCount > 0) {
        await batch.commit();
        logger.info(
            `Cleaned up ${deleteCount} stale cache entries ` +
          `(unused for ${daysOld} days)`,
        );
      }

      return deleteCount;
    } catch (error) {
      logger.error("Error during cache cleanup:", error);
      return 0;
    }
  }
}

module.exports = {NutritionCache};

