app [target] {
	docx: "../package/main.roc",
	parser: "https://github.com/lukewilliamboswell/roc-parser/releases/download/6.0.0-rc.3.1/BBUDV8ak5oBCYRjWbQ3zNDBjXFVZydTdMPswovVkMUsT.tar.zst",
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0-rc1/47WEERg4Tv2vSQ2YZhenqkxy2TEE38sJpfUkX1UgsRR8.tar.zst",
	zip: "https://github.com/lukewilliamboswell/roc-zip/releases/download/0.3.0-rc3/8Cpaf9qGq5aA38zeGsUG91Bmk8u5pbcV9jnYUZv7d4RD.tar.zst",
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
