// Verify the exact deployed method without loading Nextcloud or its dependencies.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");

const source = fs.readFileSync(process.argv[2], "utf8");
const marker = "e.prototype.sendPostMessage=";
assert.equal(source.split(marker).length, 2);
const method = source.split(marker)[1].split(",e.prototype.sendWOPIPostMessage=")[0];
const self = { postMessage: (message, origin) => calls.push(["self", message, origin]) };
let calls = [];
const send = vm.runInNewContext(`(${method})`, { window: self, console: { debug() {} } });
const editor = { postMessage: (message, origin) => calls.push(["editor", message, origin]) };
const parent = { postMessage: (message, origin) => calls.push(["parent", message, origin]) };
const makeService = (host) => ({ targets: { parent: host, loolframe: () => editor, other: self }, targetOrigins: { parent: "https://next.example", loolframe: "https://office.example" } });

send.call(makeService(self), "parent", "status");
assert.deepEqual(calls, [], "standalone host forwarding cannot echo to itself");
send.call(makeService(parent), "parent", "status");
assert.deepEqual(calls.pop(), ["parent", "status", "https://next.example"]);
send.call(makeService(self), "loolframe", "save");
assert.deepEqual(calls.pop(), ["editor", "save", "https://office.example"]);
send.call(makeService(parent), "parent", "status", "https://explicit.example");
assert.deepEqual(calls.pop(), ["parent", "status", "https://explicit.example"]);
send.call(makeService(self), "other", "local");
assert.deepEqual(calls.pop(), ["self", "local", "*"]);
assert.deepEqual(calls, []);
console.log("5 regression cases passed: self-parent suppressed; real parent, iframe, explicit origin and other targets preserved.");
