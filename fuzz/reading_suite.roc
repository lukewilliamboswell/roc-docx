app [target] {
	docx: "../package/main.roc",
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0/H3eSzfPVYWLuu72sYBELu47Au5orUA34FBPBfeW88qaX.tar.zst",
	zip: "https://github.com/lukewilliamboswell/roc-zip/releases/download/0.3.0-rc9/HSvRadQtSCw9YgMK1bszdkSPaYdSJsATzQrZNJD5o7HC.tar.zst",
}

import star.Fuzz
import star.Star
import ParseNeverCrashesTarget
import TableReadingTarget
import StyleResolutionTarget
import NumberingResolutionTarget

# roc test runs these specifications with the suite.
import TableReadingSpec
import NumberingResolutionSpec

target = Star.suite([
	ParseNeverCrashesTarget.target,
	TableReadingTarget.target,
	StyleResolutionTarget.target,
	NumberingResolutionTarget.target,
])
