// One row per known customer with net revenue in each year, from the Invoices table.
let
    Source = Excel.CurrentWorkbook(){[Name = "Invoices"]}[Content],
    Known = Table.SelectRows(Source, each [Status] = "Kept" and [Customer] <> 0),
    Grouped = Table.Group(Known, {"Customer"}, {
        {"Year 1", each Number.Round(List.Sum(Table.SelectRows(_, each [Business Year] = "Year 1")[Amount] & {0}), 4), type number},
        {"Year 2", each Number.Round(List.Sum(Table.SelectRows(_, each [Business Year] = "Year 2")[Amount] & {0}), 4), type number}}),
    Typed = Table.TransformColumnTypes(Grouped, {{"Customer", Int64.Type}}),
    Sorted = Table.Sort(Typed, {{"Customer", Order.Ascending}})
in
    Sorted
