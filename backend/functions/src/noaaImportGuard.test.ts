import { readdirSync, readFileSync, statSync } from "node:fs";
import { join, relative } from "node:path";
import { describe, expect, it } from "vitest";

const SRC_ROOT = __dirname;
const ALLOWED_NOAA_IMPORTERS = new Set([join(SRC_ROOT, "domain/refreshForecastCache.ts")]);
const NOAA_IMPORT_PATTERN = /(?:from\s+|import\s*\()\s*["'][^"']*\/integrations\/noaaApi["']/;

const listSourceFiles = (directory: string): string[] => {
  const entries = readdirSync(directory);
  const files: string[] = [];

  for (const entry of entries) {
    const fullPath = join(directory, entry);
    const stats = statSync(fullPath);

    if (stats.isDirectory()) {
      files.push(...listSourceFiles(fullPath));
      continue;
    }

    if (entry.endsWith(".ts") && !entry.endsWith(".test.ts")) {
      files.push(fullPath);
    }
  }

  return files;
};

describe("NOAA import guard", () => {
  it("allows noaaApi imports only from refresh modules", () => {
    const violations = listSourceFiles(SRC_ROOT)
      .filter((filePath) => !ALLOWED_NOAA_IMPORTERS.has(filePath))
      .filter((filePath) => NOAA_IMPORT_PATTERN.test(readFileSync(filePath, "utf8")))
      .map((filePath) => relative(SRC_ROOT, filePath));

    expect(violations).toEqual([]);
  });
});
