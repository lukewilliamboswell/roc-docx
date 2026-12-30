import star.Fuzz
import star.Star
import docx.Document
import docx.WmlRead
import docx.XmlTree

## Reading a body of tables gives back the tables a program wrote: every
## row with the grid columns it skips, every cell with its text, the columns
## it spans and its vertical merge, nested tables in their cells, and cells
## and rows inside content controls in their place. Table and cell margins
## and the row splitting policy stay distinct. Every width written with
## a fraction is rounded with exactly one diagnostic.
##
## Allocation ratchets, which only ever move down: reading allocates at most
## linearly in the tree's nodes and attributes and keeps at most linearly
## many bytes live, and each declared example allocates no more than it did
## when its ceiling was set. The large declared table, sixteen times the
## small one, allocates, requests and holds live at most sixteen times what
## the small one does in the same run. Raising a ceiling needs a cause recorded in the
## pull request.
test! : List(U8) => Fuzz.Outcome
test! = |program| {
	written = write(program)
	cost = agree!(written)
	match exact_ceiling(program) {
		Ok(ceiling) =>
			if cost.allocations > ceiling {
				crash "a declared table allocated ${cost.allocations.to_str()} times, above its ceiling of ${ceiling.to_str()}"
			}

		Err(NotDeclared) => {}
	}
	if program == large_program {
		small = agree!(write(small_program))
		if cost.allocations > 16 * small.allocations or cost.requested_bytes > 16 * small.requested_bytes or cost.held_bytes > 16 * small.held_bytes {
			crash "the large table cost more than sixteen times the small one"
		}
	}
	Fuzz.keep
}

generator : Fuzz.Generator(List(U8))
generator = Fuzz.bytes

# A table as the program wrote it: each row with the grid columns it skips
# and its cells.
Written : { xml : Str, rows : List(WrittenRow), fractions : U64, padding : Document.Width }

WrittenRow : { before : U64, after : U64, cant_split : Document.OnOff, cells : List(WrittenCell) }

WrittenCell : { text : Str, span : U64, merge : [Unset, Restart, Continue], nested : Bool, padding : Document.Width }

# Read a written table, measuring the reading, and check it against what was
# written. Returns the allocations and reallocations reading made, the bytes
# it requested and the most it held live beyond entry.
agree! : Written => { allocations : U64, requested_bytes : U64, held_bytes : U64 }
agree! = |written| {
	tree = XmlTree.parse(written.xml.to_utf8(), {}) ?? crash "a written table is not XML"
	{ value: read, stats } = Star.measure!("wml-read-body", || WmlRead.read_body(tree, { relationships: [], footnotes: [], endnotes: [], comments: [] }))
	check_linear(stats, size(tree))
	table = match read.blocks {
		[Table(only)] => only
		_ => crash "the body is not one table"
	}
	if table.properties.cell_margins != { ..Document.no_cell_margins, top: written.padding } {
		crash "a table has different default margins"
	}
	rows = Document.table_rows(table)
	if rows.len() != written.rows.len() {
		crash "the table has a different number of rows"
	}
	for pair in List.map2(rows, written.rows, |row, expected| { row, expected }) {
		if pair.row.properties.grid_before != columns(pair.expected.before) or pair.row.properties.grid_after != columns(pair.expected.after) {
			crash "a row skips different grid columns"
		}
		if pair.row.properties.cant_split != pair.expected.cant_split {
			crash "a row has a different page break policy"
		}
		cells = Document.row_cells(pair.row)
		if cells.len() != pair.expected.cells.len() {
			crash "a row has a different number of cells"
		}
		for cell_pair in List.map2(cells, pair.expected.cells, |cell, expected| { cell, expected }) {
			if !same_cell(cell_pair.cell, cell_pair.expected) {
				crash "a cell reads differently from how it was written"
			}
		}
	}
	if read.diagnostics.len() != written.fractions {
		crash "the widths written with a fraction and the diagnostics differ"
	}
	{ allocations: stats.allocs + stats.reallocs, requested_bytes: stats.requested_bytes, held_bytes: stats.peak_live_bytes - stats.entry_live_bytes }
}

same_cell : Document.Cell, WrittenCell -> Bool
same_cell = |cell, expected| {
	span = if (expected.span == 1) Unset else Columns(expected.span)
	content_agrees = match cell.content {
		[Table(nested), Paragraph(paragraph)] if expected.nested => Document.table_rows(nested).len() == 1 and Document.paragraph_text(paragraph) == expected.text
		[Paragraph(paragraph)] if !expected.nested => Document.paragraph_text(paragraph) == expected.text
		_ => Bool.False
	}
	cell.properties.span == span and cell.properties.merge == expected.merge
		and cell.properties.margins == { ..Document.no_cell_margins, left: expected.padding }
		and content_agrees
}

columns : U64 -> [Unset, Columns(U64)]
columns = |count| if (count == 0) Unset else Columns(count)

# Reading allocates at most linearly in the tree's nodes and attributes,
# and the bytes it holds live beyond the tree grow at most linearly.
check_linear : Star.Stats, U64 -> {}
check_linear = |stats, nodes| {
	if stats.allocs + stats.reallocs > linear_allocation_ceiling(nodes) {
		crash "reading allocated more than linearly in the tree's nodes"
	}
	if stats.peak_live_bytes - stats.entry_live_bytes > linear_memory_ceiling(nodes) {
		crash "reading held more than linearly many bytes live"
	}
	{}
}

# Measured on nightly-2026-11-07: the declared tables, of 261 and 4,041
# nodes, took 3.4 allocations and 350 bytes live per node while
# compatibility processing came first; 2.7 and 235 without it.
linear_allocation_ceiling : U64 -> U64
linear_allocation_ceiling = |nodes| 64 + 4 * nodes

linear_memory_ceiling : U64 -> U64
linear_memory_ceiling = |nodes| 16_384 + 512 * nodes

# The nodes and attributes of a tree.
size : XmlTree.Node -> U64
size = |node|
	match node {
		Text(_) => 1
		Element(element) => element.children.fold(1 + element.attributes.len(), |total, child| total + size(child))
	}

# Exact ceilings: the allocations and reallocations of reading each declared
# table, as measured on nightly-2026-11-27-f79ae91.
exact_ceiling : List(U8) -> Try(U64, [NotDeclared])
exact_ceiling = |program|
	if program == small_program {
		Ok(191)
	} else if program == large_program {
		Ok(2_955)
	} else if program == padded_program {
		Ok(30)
	} else {
		Err(NotDeclared)
	}

# The small and large declared tables repeat one program, the large one
# sixteen times as often. Reading them requests 77,624 and 1,214,028
# bytes and holds 76,924 and 1,200,784 live.
small_program : List(U8)
small_program = List.join(List.repeat(program_unit, 4))

large_program : List(U8)
large_program = List.join(List.repeat(program_unit, 64))

# A row that skips a grid column before its cells, then a plain cell, a
# spanning cell, a cell starting a merge, a nested table, a cell in a content
# control and one with a fractional width; a new row with a cell continuing
# the merge.
program_unit : List(U8)
program_unit = [8 + 6, 1, 8 + 2, 3, 5, 7, 8 + 7, 0, 4]

padded_program : List(U8)
padded_program = [129, 8, 9, 16, 1]

wordprocessingml : Str
wordprocessingml = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"

# The table a program describes, one step a byte: the low three bits choose
# the step and the rest its variant. A row is closed and a new one started
# by step 0, whose variant selects the next row's splitting policy. The high
# bit of the first byte requests a table margin. A nonzero variant of step 1
# overrides a cell's left margin with a fractional width.
write : List(U8) -> Written
write = |program| {
	padding = match program {
		[first, ..] if first >= 128 => Twips(first.to_i64())
		_ => Unset
	}
	table_xml = match padding {
		Twips(amount) => "<w:tblCellMar><w:top w:w='${amount.to_str()}'/></w:tblCellMar>"
		_ => ""
	}
	var $rows = List.with_capacity(program.len())
	var $row = { before: 0, after: 0, cant_split: Unset, cells: List.with_capacity(8) }
	var $row_xml = List.with_capacity(8)
	var $xml = List.with_capacity(program.len())
	var $fractions = 0.U64
	for byte in program {
		variant = (byte // 8).to_u64()
		text = "c${List.len($row.cells).to_str()}"
		plain : WrittenCell
		plain = {
			text,
			span: 1,
			merge: Unset,
			nested: Bool.False,
			padding: Unset,
		}
		step = match byte % 8 {
			0 => Row
			1 => {
				properties = if (variant == 0) "" else "<w:tcMar><w:left w:w='${variant.to_str()}.5'/></w:tcMar>"
				if variant != 0 {
					$fractions = $fractions + 1
				}
				Cell({
					properties,
					content: paragraph(text),
					cell: {
						..plain,
						padding: if (variant == 0) Unset else Twips(variant.to_i64_wrap() + 1),
					},
				})
			}
			2 => Cell({ properties: "<w:gridSpan w:val='${(2 + variant % 3).to_str()}'/>", content: paragraph(text), cell: { ..plain, span: 2 + variant % 3 } })
			3 => Cell({ properties: "<w:vMerge w:val='restart'/>", content: paragraph(text), cell: { ..plain, merge: Restart } })
			4 => Cell({ properties: if (variant % 2 == 0) "<w:vMerge/>" else "<w:vMerge w:val='continue'/>", content: paragraph(text), cell: { ..plain, merge: Continue } })
			5 => Cell({ properties: "", content: "<w:tbl><w:tr><w:tc>${paragraph("inner")}</w:tc></w:tr></w:tbl>${paragraph(text)}", cell: { ..plain, nested: Bool.True } })
			6 => Skip(variant % 3, (variant // 3) % 3)
			_ =>
				if variant % 2 == 0 {
					Controlled(paragraph(text), plain)
				} else {
					Fraction(paragraph(text), plain)
				}
		}
		match step {
			Row => {
				$rows = List.append($rows, $row)
				$xml = List.append($xml, row_xml($row, $row_xml))
				cant_split = match variant % 3 {
					0 => Unset
					1 => On
					_ => Off
				}
				$row = { before: 0, after: 0, cant_split, cells: List.with_capacity(8) }
				$row_xml = List.with_capacity(8)
			}

			Cell({ properties, content, cell }) => {
				$row = { ..$row, cells: List.append($row.cells, cell) }
				$row_xml = List.append($row_xml, "<w:tc><w:tcPr>${properties}</w:tcPr>${content}</w:tc>")
			}

			Skip(before, after) => {
				$row = { ..$row, before: before, after: after }
			}

			Controlled(content, cell) => {
				$row = { ..$row, cells: List.append($row.cells, cell) }
				$row_xml = List.append($row_xml, "<w:sdt><w:sdtPr/><w:sdtContent><w:tc>${content}</w:tc></w:sdtContent></w:sdt>")
			}

			Fraction(content, cell) => {
				$fractions = $fractions + 1
				$row = { ..$row, cells: List.append($row.cells, cell) }
				$row_xml = List.append($row_xml, "<w:tc><w:tcPr><w:tcW w:w='1000.5' w:type='dxa'/></w:tcPr>${content}</w:tc>")
			}
		}
	}
	rows = List.append($rows, $row)
	xml = List.append($xml, row_xml($row, $row_xml))
	grid = "<w:tblGrid><w:gridCol w:w='1000'/></w:tblGrid>"
	{ xml: "<w:document xmlns:w='${wordprocessingml}'><w:body><w:tbl><w:tblPr>${table_xml}</w:tblPr>${grid}${Str.join_with(xml, "")}</w:tbl></w:body></w:document>", rows, padding, fractions: $fractions }
}

row_xml : WrittenRow, List(Str) -> Str
row_xml = |row, cells| {
	skipped = |name, count| if (count == 0) "" else "<w:${name} w:val='${count.to_str()}'/>"
	splitting = match row.cant_split {
		Unset => ""
		On => "<w:cantSplit/>"
		Off => "<w:cantSplit w:val='0'/>"
	}
	"<w:tr><w:trPr>${skipped("gridBefore", row.before)}${skipped("gridAfter", row.after)}${splitting}</w:trPr>${Str.join_with(cells, "")}</w:tr>"
}

paragraph : Str -> Str
paragraph = |text| "<w:p><w:r><w:t>${text}</w:t></w:r></w:p>"

TableReadingTarget := [].{
	target = Fuzz.target_with!({
		name: "table-reading",
		examples: [
			Fuzz.example({ name: "padded-table", revision: "1", make: || padded_program }),
			Fuzz.example({ name: "small-table", revision: "1", make: || small_program }),
			Fuzz.example({ name: "large-table", revision: "1", make: || large_program }),
		],
		generator,
		test!,
		show: |program| Str.inspect(program),
	})
}
