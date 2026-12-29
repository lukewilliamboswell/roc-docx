## Read and write Word documents (`.docx`) in pure Roc: their text,
## structure, formatting, comments and tracked changes.
##
## [Docx] is where an application starts: it parses a document, answers
## queries about it, edits its comments, tracked changes and text, and writes
## it back. [Build] and [Kit] make new documents, [Document] is the model the
## queries give, and [Limits] bounds what an untrusted document may consume.
package
	[Build, Comments, Document, Docx, Kit, Lenient, Limits, Mce, Numbering, Opc, Revisions, Snapshot, Styles, WmlRead, WmlWrite, XmlTree]
	{
		parser: "https://github.com/lukewilliamboswell/roc-parser/releases/download/10.0.0/9aBn5scsUBbtojAT2c8n6wmHDuJCBMscWSL1JnbKfy4P.tar.zst",
		zip: "https://github.com/lukewilliamboswell/roc-zip/releases/download/0.3.0-rc9/HSvRadQtSCw9YgMK1bszdkSPaYdSJsATzQrZNJD5o7HC.tar.zst",
	}
