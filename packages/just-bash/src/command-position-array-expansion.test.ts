import { describe, expect, it } from "vitest";
import { Bash } from "./Bash.js";
import { defineCommand } from "./custom-commands.js";

describe("command-position array expansion", () => {
  const addMembers = defineCommand("add-members", async (args) => ({
    stdout: `${JSON.stringify({ args })}\n`,
    stderr: "",
    exitCode: 0,
  }));

  it('invokes a custom command from "${arr[@]}"', async () => {
    const bash = new Bash({ customCommands: [addMembers] });
    const result = await bash.exec(`
add_cmd=(add-members --session-id s --jid a --jid b)
"\${add_cmd[@]}"
`);

    expect(result.stdout).toBe(
      '{"args":["--session-id","s","--jid","a","--jid","b"]}\n',
    );
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });

  it("invokes a custom command from ${arr[@]}", async () => {
    const bash = new Bash({ customCommands: [addMembers] });
    const result = await bash.exec(`
add_cmd=(add-members --session-id s --jid a --jid b)
\${add_cmd[@]}
`);

    expect(result.stdout).toBe(
      '{"args":["--session-id","s","--jid","a","--jid","b"]}\n',
    );
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });

  it('preserves quoted array elements in "${arr[@]}" command position', async () => {
    const bash = new Bash({ customCommands: [addMembers] });
    const result = await bash.exec(`
add_cmd=(add-members "a b")
"\${add_cmd[@]}"
`);

    expect(result.stdout).toBe('{"args":["a b"]}\n');
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });

  it("splits unquoted array elements in ${arr[@]} command position", async () => {
    const bash = new Bash({ customCommands: [addMembers] });
    const result = await bash.exec(`
add_cmd=(add-members "a b")
\${add_cmd[@]}
`);

    expect(result.stdout).toBe('{"args":["a","b"]}\n');
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });

  it('treats "${arr[*]}" as a single command name', async () => {
    const bash = new Bash();
    const result = await bash.exec(`
arr=(echo hello world)
"\${arr[*]}"
`);

    expect(result.stdout).toBe("");
    expect(result.stderr).toBe("bash: echo hello world: command not found\n");
    expect(result.exitCode).toBe(127);
  });

  it("treats an empty array in command position as a no-op", async () => {
    const bash = new Bash();
    const result = await bash.exec(`
arr=()
"\${arr[@]}"
`);

    expect(result.stdout).toBe("");
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });

  it("shifts subsequent words into command position when the expanded array is empty", async () => {
    const bash = new Bash();
    const result = await bash.exec(`
arr=()
"\${arr[@]}" echo hi
`);

    expect(result.stdout).toBe("hi\n");
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });

  it("uses the same command-position expansion for builtins", async () => {
    const bash = new Bash();
    const result = await bash.exec(`
arr=(echo a b)
"\${arr[@]}"
`);

    expect(result.stdout).toBe("a b\n");
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });

  it("uses the same command-position expansion for normal command lookup", async () => {
    const bash = new Bash({
      files: {
        "/input.txt": "hello\n",
      },
    });
    const result = await bash.exec(`
arr=(cat /input.txt)
"\${arr[@]}"
`);

    expect(result.stdout).toBe("hello\n");
    expect(result.stderr).toBe("");
    expect(result.exitCode).toBe(0);
  });
});
