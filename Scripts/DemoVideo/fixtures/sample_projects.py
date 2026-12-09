"""The two sample projects in the demo home, each a git repository, and the file contents their sessions quote."""
import shutil
import subprocess

from demo_paths import PROJECTS

RATE_LIMIT_BEFORE = """import { Router } from "express";
import { storeUpload } from "./storage.js";

export const uploads = Router();

uploads.post("/upload", async (request, response) => {
  const file = await storeUpload(request);
  response.status(201).json(file);
});
"""

RATE_LIMIT_IMPORT_BEFORE = 'import { Router } from "express";'
RATE_LIMIT_IMPORT_AFTER = 'import { Router } from "express";\nimport { rateLimit } from "../middleware/rateLimit.js";'
RATE_LIMIT_ROUTE_BEFORE = 'uploads.post("/upload", async (request, response) => {'
RATE_LIMIT_ROUTE_AFTER = 'uploads.post("/upload", rateLimit({ perMinute: 30 }), async (request, response) => {'
RATE_LIMIT_AFTER = (RATE_LIMIT_BEFORE.replace(RATE_LIMIT_IMPORT_BEFORE, RATE_LIMIT_IMPORT_AFTER)
                    .replace(RATE_LIMIT_ROUTE_BEFORE, RATE_LIMIT_ROUTE_AFTER))

RATE_LIMIT_MIDDLEWARE = """import type { NextFunction, Request, Response } from "express";

type Window = { count: number; resetsAt: number };

export function rateLimit({ perMinute }: { perMinute: number }) {
  const windows = new Map<string, Window>();

  return (request: Request, response: Response, next: NextFunction) => {
    const key = request.header("x-api-key") ?? request.ip;
    const now = Date.now();
    const window = windows.get(key);
    if (!window || window.resetsAt <= now) {
      windows.set(key, { count: 1, resetsAt: now + 60_000 });
      return next();
    }
    if (window.count >= perMinute) {
      response.set("Retry-After", String(Math.ceil((window.resetsAt - now) / 1000)));
      return response.status(429).json({ error: "Too many requests" });
    }
    window.count += 1;
    next();
  };
}
"""

UPLOADS_TEST_BEFORE = """import { test, expect } from "vitest";
import { request } from "./testClient.js";

test("stores an upload", async () => {
  const response = await request.post("/upload").attach("file", "fixtures/photo.jpg");
  expect(response.status).toBe(201);
});
"""

UPLOADS_TEST_AFTER = UPLOADS_TEST_BEFORE + """
test("returns 429 after 30 uploads a minute", async () => {
  for (let index = 0; index < 30; index += 1) {
    await request.post("/upload").set("x-api-key", "demo").attach("file", "fixtures/photo.jpg");
  }
  const response = await request.post("/upload").set("x-api-key", "demo");
  expect(response.status).toBe(429);
  expect(response.headers["retry-after"]).toBeDefined();
});
"""

CHECKOUT_TEST = """import { test, expect } from "vitest";
import { renderCheckout } from "./checkout.js";

test("shows the total after a coupon", async () => {
  const page = renderCheckout({ coupon: "SPRING" });
  expect(page.total()).toBe("$42.00");
});
"""

ORBIT_WEB = PROJECTS / "orbit-web"
ORBIT_API = PROJECTS / "orbit-api"


def git(project, *arguments):
    subprocess.run(["git", "-C", str(project), "-c", "user.name=Demo", "-c", "user.email=demo@example.invalid",
                    *arguments], check=True, capture_output=True)


def write_project(project, files, uncommitted=None):
    if project.exists():
        shutil.rmtree(project)
    for relative_path, text in files.items():
        path = project / relative_path
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
    subprocess.run(["git", "init", "-q", "-b", "main", str(project)], check=True)
    git(project, "add", ".")
    git(project, "commit", "-qm", "Initial commit")
    for relative_path, text in (uncommitted or {}).items():
        path = project / relative_path
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)


def write_sample_projects():
    write_project(ORBIT_WEB, {
        "package.json": '{ "name": "orbit-web", "version": "3.1.0" }\n',
        "src/checkout.test.ts": CHECKOUT_TEST,
        "src/theme.ts": 'export const theme = {\n  accent: "#2f6bff",\n  radius: 8,\n};\n',
    }, uncommitted={"src/theme.ts": 'export const theme = {\n  accent: "#2f6bff",\n  radius: 8,\n  darkMode: "system",\n};\n'})
    write_project(ORBIT_API, {
        "package.json": '{ "name": "orbit-api", "version": "2.4.0" }\n',
        "src/routes/uploads.ts": RATE_LIMIT_BEFORE,
        "src/routes/uploads.test.ts": UPLOADS_TEST_BEFORE,
    }, uncommitted={
        "src/routes/uploads.ts": RATE_LIMIT_AFTER,
        "src/routes/uploads.test.ts": UPLOADS_TEST_AFTER,
        "src/middleware/rateLimit.ts": RATE_LIMIT_MIDDLEWARE,
    })
    return [ORBIT_WEB, ORBIT_API]
