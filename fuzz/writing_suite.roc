app [target] {
	docx: "../package/main.roc",
	parser: "https://github.com/lukewilliamboswell/roc-parser/releases/download/10.0.0/9aBn5scsUBbtojAT2c8n6wmHDuJCBMscWSL1JnbKfy4P.tar.zst",
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0/H3eSzfPVYWLuu72sYBELu47Au5orUA34FBPBfeW88qaX.tar.zst",
	zip: "https://github.com/lukewilliamboswell/roc-zip/releases/download/0.3.0-rc9/3bbd5yB6NTUWFuiNQpuswL6Kb5ZP11edetM8qDw7Vymv.tar.zst",
}

import star.Fuzz
import star.Star
import DocumentRoundtripTarget
import StructureOracleTarget
import BuildDocumentTarget

# roc test runs these specifications with the suite.
import DocumentRoundtripSpec
import BuildDocumentSpec

target = Star.suite([
	DocumentRoundtripTarget.target,
	StructureOracleTarget.target,
	BuildDocumentTarget.target,
])
