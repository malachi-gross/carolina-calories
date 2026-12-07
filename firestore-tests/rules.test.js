// Firestore security rules tests. Run from the repo root:
//   firebase emulators:exec --only firestore --project demo-carolina-calories "npm --prefix firestore-tests test"

import { readFileSync } from "node:fs";
import { after, before, beforeEach, describe, test } from "node:test";
import { assertFails, assertSucceeds, initializeTestEnvironment } from "@firebase/rules-unit-testing";
import { deleteDoc, doc, getDoc, setDoc, Timestamp } from "firebase/firestore";

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-carolina-calories",
    firestore: { rules: readFileSync(new URL("../firestore.rules", import.meta.url), "utf8") },
  });
});
after(() => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "menus/chase_2026-12-05"), { location: "chase" });
    await setDoc(doc(db, "recipes/8260"), { name: "Waffle" });
    await setDoc(doc(db, "ai_usage/alice"), { count: 1 });
    await setDoc(doc(db, "sync_runs/r1"), { ok: true });
    await setDoc(doc(db, "locations/chase/daily_menus/2026-12-05"), { items: [] });
  });
});

const alice = () => env.authenticatedContext("alice").firestore();
const bob = () => env.authenticatedContext("bob").firestore();
const anon = () => env.unauthenticatedContext().firestore();

const entry = (overrides = {}) => ({
  date: "2026-12-05",
  meal: "Lunch",
  name: "Waffle",
  servings: 1.5,
  calories: 90,
  nutrients: { protein_g: 3 },
  recipe_id: "8260",
  location: "chase",
  logged_at: Timestamp.now(),
  ...overrides,
});

describe("public dining data", () => {
  test("signed-in users can read", async () => {
    await assertSucceeds(getDoc(doc(alice(), "menus/chase_2026-12-05")));
    await assertSucceeds(getDoc(doc(alice(), "recipes/8260")));
  });
  test("anonymous visitors cannot read", async () => {
    await assertFails(getDoc(doc(anon(), "menus/chase_2026-12-05")));
  });
  test("nobody can write from a client", async () => {
    await assertFails(setDoc(doc(alice(), "menus/chase_2026-12-05"), { location: "hacked" }));
    await assertFails(setDoc(doc(alice(), "recipes/new"), { name: "x" }));
  });
});

describe("server-only collections", () => {
  test("ai_usage is readable by its owner only, and sync_runs are hidden", async () => {
    await assertSucceeds(getDoc(doc(alice(), "ai_usage/alice")));
    await assertFails(getDoc(doc(bob(), "ai_usage/alice")));
    await assertFails(setDoc(doc(alice(), "ai_usage/alice"), { count: 0 }));
    await assertFails(getDoc(doc(alice(), "sync_runs/r1")));
  });
});

describe("profile", () => {
  test("owner can write a valid profile", async () => {
    await assertSucceeds(setDoc(doc(alice(), "users/alice"), { display_name: "Alice", goals: { calories: 2200, protein_g: 150 }, onboarded: true }));
  });
  test("rejects unknown fields and bad goals", async () => {
    await assertFails(setDoc(doc(alice(), "users/alice"), { is_admin: true }));
    await assertFails(setDoc(doc(alice(), "users/alice"), { goals: { calories: -5 } }));
    await assertFails(setDoc(doc(alice(), "users/alice"), { goals: { calories: "lots" } }));
  });
  test("other users cannot read or write it", async () => {
    await setDoc(doc(alice(), "users/alice"), { display_name: "Alice" });
    await assertFails(getDoc(doc(bob(), "users/alice")));
    await assertFails(setDoc(doc(bob(), "users/alice"), { display_name: "Bob" }));
  });
});

describe("entries", () => {
  test("owner can log, read and delete", async () => {
    const ref = doc(alice(), "users/alice/entries/e1");
    await assertSucceeds(setDoc(ref, entry()));
    await assertSucceeds(setDoc(doc(alice(), "users/alice/entries/e2"), entry({ planned: true, date: "2026-12-09" })));
    await assertSucceeds(getDoc(ref));
    await assertSucceeds(deleteDoc(ref));
  });
  test("rejects malformed entries", async () => {
    const ref = doc(alice(), "users/alice/entries/e1");
    await assertFails(setDoc(ref, entry({ date: "12/05/2026" })));
    await assertFails(setDoc(ref, entry({ servings: 0 })));
    await assertFails(setDoc(ref, entry({ calories: -1 })));
    await assertFails(setDoc(ref, entry({ name: "" })));
    await assertFails(setDoc(ref, entry({ extra: "field" })));
    const { logged_at, ...missing } = entry();
    await assertFails(setDoc(ref, missing));
  });
  test("other users cannot touch them", async () => {
    await setDoc(doc(alice(), "users/alice/entries/e1"), entry());
    await assertFails(getDoc(doc(bob(), "users/alice/entries/e1")));
    await assertFails(setDoc(doc(bob(), "users/alice/entries/e9"), entry()));
  });
});

describe("weights", () => {
  test("keyed by date with a sane value", async () => {
    await assertSucceeds(setDoc(doc(alice(), "users/alice/weights/2026-12-05"), { kg: 72.5, logged_at: Timestamp.now() }));
    await assertFails(setDoc(doc(alice(), "users/alice/weights/today"), { kg: 72.5 }));
    await assertFails(setDoc(doc(alice(), "users/alice/weights/2026-12-05"), { kg: 900 }));
  });
});

describe("profile v4 fields", () => {
  const full = {
    display_name: "Alice", sex: "female", activity_level: "moderate", intent: "goal", birth_year: 2005, height_cm: 168,
    goals: { mode: "lose", calories: 1900, protein_g: 120, rate_kg_per_week: -0.25, weight_kg: 60 },
    prefs: { units: "imperial", hide_calories: false, hide_weight: true, hide_goals: false, diet: ["halal"], allergens: ["sesame"], emphasis: ["protein", "low_fat"], notify_favorites: true, location_hints: false },
    tdee: { estimate: 2240, source: "adaptive", updated_at: Timestamp.now() },
    onboarded: true,
  };
  test("accepts a complete profile", async () => {
    await assertSucceeds(setDoc(doc(alice(), "users/alice"), full));
  });
  test("rejects bad enums and ranges", async () => {
    await assertFails(setDoc(doc(alice(), "users/alice"), { ...full, sex: "robot" }));
    await assertFails(setDoc(doc(alice(), "users/alice"), { ...full, activity_level: "extreme" }));
    await assertFails(setDoc(doc(alice(), "users/alice"), { ...full, goals: { ...full.goals, rate_kg_per_week: -3 } }));
    await assertFails(setDoc(doc(alice(), "users/alice"), { ...full, goals: { ...full.goals, mode: "starve" } }));
    await assertFails(setDoc(doc(alice(), "users/alice"), { ...full, prefs: { ...full.prefs, is_admin: true } }));
    await assertFails(setDoc(doc(alice(), "users/alice"), { ...full, tdee: { estimate: 200 } }));
  });
  test("dining emphasis is a known list, never both carb directions", async () => {
    const withEmphasis = (emphasis) => setDoc(doc(alice(), "users/alice"), { ...full, prefs: { ...full.prefs, emphasis } });
    await assertSucceeds(withEmphasis([]));
    await assertSucceeds(withEmphasis(["high_carb"]));
    await assertFails(withEmphasis(["keto"]));
    await assertFails(withEmphasis("protein"));
    await assertFails(withEmphasis(["low_carb", "high_carb"]));
  });
});

describe("days, devices, favorites", () => {
  test("days are readable by the owner but only the server writes them", async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), "users/alice/days/2026-12-05"), { calories: 1 }));
    await assertSucceeds(getDoc(doc(alice(), "users/alice/days/2026-12-05")));
    await assertFails(getDoc(doc(bob(), "users/alice/days/2026-12-05")));
    await assertFails(setDoc(doc(alice(), "users/alice/days/2026-12-05"), { calories: 0 }));
  });
  test("devices hold only a platform", async () => {
    await assertSucceeds(setDoc(doc(alice(), "users/alice/devices/tok123"), { platform: "ios", updated_at: Timestamp.now() }));
    await assertFails(setDoc(doc(alice(), "users/alice/devices/tok123"), { platform: "windows" }));
    await assertFails(setDoc(doc(bob(), "users/alice/devices/tok999"), { platform: "ios" }));
  });
  test("favorites need a name", async () => {
    await assertSucceeds(setDoc(doc(alice(), "users/alice/favorites/f1"), { name: "Waffle", recipe_id: "8260", added_at: Timestamp.now() }));
    await assertFails(setDoc(doc(alice(), "users/alice/favorites/f2"), { recipe_id: "8260" }));
    await assertFails(setDoc(doc(alice(), "users/alice/favorites/f3"), { name: "Waffle", secret: 1 }));
  });
  test("entries accept a known source only", async () => {
    await assertSucceeds(setDoc(doc(alice(), "users/alice/entries/s1"), entry({ source: "menu" })));
    await assertFails(setDoc(doc(alice(), "users/alice/entries/s2"), entry({ source: "hacker" })));
  });
});

// v3 is still live in the same project; these keep it working.
describe("v3 app compatibility", () => {
  const v3Profile = {
    name: "Alice", age: 20, weight: 150, height: 66, gender: "female",
    activityLevel: "moderate", goal: "maintain", nutritionTargets: { calories: 2000 },
    weightGoal: { target: 140 }, setupComplete: true, accountSetup: true,
    createdAt: Timestamp.now(),
  };
  test("v3 can still save its profile, and v4 can merge onto it", async () => {
    await assertSucceeds(setDoc(doc(alice(), "users/alice"), v3Profile));
    await assertSucceeds(setDoc(doc(alice(), "users/alice"), { onboarded: true, intent: "track" }, { merge: true }));
    await assertFails(setDoc(doc(alice(), "users/alice"), { goals: { calories: -1 } }, { merge: true }));
    await assertFails(setDoc(doc(alice(), "users/alice"), { is_admin: true }, { merge: true }));
  });
  test("a profile from a 2024 build still takes v3's merge updates", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "users/alice"), {
        ...v3Profile, targetCalories: 2000, macros: { protein: 150 }, manualGoals: false,
      });
    });
    await assertSucceeds(setDoc(doc(alice(), "users/alice"), { weight: 149 }, { merge: true }));
    await assertSucceeds(setDoc(doc(alice(), "users/alice"), { onboarded: true }, { merge: true }));
  });
  test("v3 subcollections are the owner's only", async () => {
    for (const c of ["logs", "weight_logs", "meal_plans", "menu_favorites", "manual_favorites", "favorite_stations"]) {
      await assertSucceeds(setDoc(doc(alice(), `users/alice/${c}/x`), { any: 1 }));
      await assertSucceeds(getDoc(doc(alice(), `users/alice/${c}/x`)));
      await assertFails(getDoc(doc(bob(), `users/alice/${c}/x`)));
    }
    await assertFails(setDoc(doc(alice(), "users/alice/secrets/x"), { any: 1 }));
  });
  test("v3 menus are readable when signed in, never writable", async () => {
    await assertSucceeds(getDoc(doc(alice(), "locations/chase/daily_menus/2026-12-05")));
    await assertFails(getDoc(doc(anon(), "locations/chase/daily_menus/2026-12-05")));
    await assertFails(setDoc(doc(alice(), "locations/chase/daily_menus/2026-12-05"), { items: [] }));
    await assertFails(getDoc(doc(alice(), "locations/chase/other/x")));
  });
});
