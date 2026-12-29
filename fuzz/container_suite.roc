app [target] {
	docx: "../package/main.roc",
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0-rc1/47WEERg4Tv2vSQ2YZhenqkxy2TEE38sJpfUkX1UgsRR8.tar.zst",
	zip: "https://github.com/lukewilliamboswell/roc-zip/releases/download/0.3.0-rc8/GLL1VBiD7JmjFRvtdb1q7MuN5Qkfrs8NTxH3TEhs4hbo.tar.zst",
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
