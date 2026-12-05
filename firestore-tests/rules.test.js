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
  test("ai_usage and sync_runs are hidden", async () => {
    await assertFails(getDoc(doc(alice(), "ai_usage/alice")));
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
