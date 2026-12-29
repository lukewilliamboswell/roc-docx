app [target] {
	docx: "../package/main.roc",
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0/H3eSzfPVYWLuu72sYBELu47Au5orUA34FBPBfeW88qaX.tar.zst",
	zip: "https://github.com/lukewilliamboswell/roc-zip/releases/download/0.3.0-rc9/3bbd5yB6NTUWFuiNQpuswL6Kb5ZP11edetM8qDw7Vymv.tar.zst",
}

import star.Fuzz
import star.Star
import OpcOpenTarget
import ZipOpcRoundtripTarget
import XmlNamespaceRoundtripTarget
import MceProcessingTarget

# roc test runs these specifications with the suite.
import OpcOpenSpec
import ZipOpcRoundtripSpec
import MceProcessingSpec

target = Star.suite([
	OpcOpenTarget.target,
	ZipOpcRoundtripTarget.target,
	XmlNamespaceRoundtripTarget.target,
	MceProcessingTarget.target,
])
