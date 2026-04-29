import { afterEach, beforeEach, describe, it } from "vitest";
import {
  cleanupTestDir,
  compareOutputs,
  createTestDir,
  setupFiles,
} from "./fixture-runner.js";

describe("command-position array expansion - Real Bash Comparison", () => {
  let testDir: string;

  beforeEach(async () => {
    testDir = await createTestDir();
  });

  afterEach(async () => {
    await cleanupTestDir(testDir);
  });

  it('matches "${arr[@]}" for multiple command words', async () => {
    const env = await setupFiles(testDir, {});
    await compareOutputs(
      env,
      testDir,
      'show(){ printf "<%s>\\n" "$@"; }\narr=(show a b)\n"${arr[@]}"',
    );
  });

  it("matches ${arr[@]} for multiple command words", async () => {
    const env = await setupFiles(testDir, {});
    await compareOutputs(
      env,
      testDir,
      'show(){ printf "<%s>\\n" "$@"; }\narr=(show a b)\n${arr[@]}',
    );
  });

  it('matches "${arr[@]}" when an array element contains spaces', async () => {
    const env = await setupFiles(testDir, {});
    await compareOutputs(
      env,
      testDir,
      'show(){ printf "<%s>\\n" "$@"; }\narr=(show "a b")\n"${arr[@]}"',
    );
  });

  it("matches ${arr[@]} when an array element contains spaces", async () => {
    const env = await setupFiles(testDir, {});
    await compareOutputs(
      env,
      testDir,
      'show(){ printf "<%s>\\n" "$@"; }\narr=(show "a b")\n${arr[@]}',
    );
  });

  it('matches "${arr[*]}" in command position', async () => {
    const env = await setupFiles(testDir, {});
    await compareOutputs(env, testDir, 'arr=(echo a b)\n"${arr[*]}"');
  });

  it('matches an empty "${arr[@]}" command word', async () => {
    const env = await setupFiles(testDir, {});
    await compareOutputs(env, testDir, 'arr=()\n"${arr[@]}"');
  });

  it('matches an empty "${arr[@]}" command word before later arguments', async () => {
    const env = await setupFiles(testDir, {});
    await compareOutputs(env, testDir, 'arr=()\n"${arr[@]}" echo hi');
  });
});
