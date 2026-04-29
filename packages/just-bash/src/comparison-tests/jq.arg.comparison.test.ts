import { afterEach, beforeEach, describe, it } from "vitest";
import {
  cleanupTestDir,
  compareOutputs,
  createTestDir,
  setupFiles,
} from "./fixture-runner.js";

describe("jq --arg - Real Bash Comparison", () => {
  let testDir: string;

  beforeEach(async () => {
    testDir = await createTestDir();
  });

  afterEach(async () => {
    await cleanupTestDir(testDir);
  });

  it("binds a string variable", async () => {
    const env = await setupFiles(testDir, {});
    await compareOutputs(env, testDir, "jq -n --arg name world '$name'");
  });

  it("binds multiple string variables", async () => {
    const env = await setupFiles(testDir, {});
    await compareOutputs(
      env,
      testDir,
      "jq -n --arg first hello --arg second 'a b' '[$first, $second]'",
    );
  });

  it("works together with raw input", async () => {
    const env = await setupFiles(testDir, {});
    await compareOutputs(
      env,
      testDir,
      "printf 'x\\n' | jq -R --arg prefix pre '$prefix + .'",
    );
  });
});
