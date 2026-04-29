import { describe, expect, it } from "vitest";
import { Bash } from "../../Bash.js";

describe("jq --arg", () => {
  it("binds a string variable", async () => {
    const env = new Bash();
    const result = await env.exec("jq -n --arg name world '$name'");

    expect(result.stdout).toBe('"world"\n');
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });

  it("binds multiple string variables", async () => {
    const env = new Bash();
    const result = await env.exec(
      "jq -n --arg first hello --arg second 'a b' '[$first, $second]'",
    );

    expect(result.stdout).toBe('[\n  "hello",\n  "a b"\n]\n');
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });

  it("works together with raw input", async () => {
    const env = new Bash();
    const result = await env.exec(
      "printf 'x\\n' | jq -R --arg prefix pre '$prefix + .'",
    );

    expect(result.stdout).toBe('"prex"\n');
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });

  it("errors when --arg is missing a value", async () => {
    const env = new Bash();
    const result = await env.exec("jq --arg name");

    expect(result.stdout).toBe("");
    expect(result.stderr).toBe("jq: --arg requires two arguments\n");
    expect(result.exitCode).toBe(2);
  });
});
