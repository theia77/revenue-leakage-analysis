"""Write the Power BI project (dashboard/Revenue_Leakage.pbip): data model and four pages.

    python dashboard/build_report.py                    write the tables and the report
    python dashboard/build_report.py --out DIR --data-folder DIR
                                                        a working copy with a real data path

Run build.py and run_questions.py first. Open the .pbip in Power BI Desktop, set the
DataFolder parameter (Transform data > Edit parameters) to data/processed, and refresh.
The published file carries an example path, not the author's own.
"""
import argparse
import json
import os
import shutil
import uuid
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent.parent
NAME = "Revenue_Leakage"
SCHEMA = "https://developer.microsoft.com/json-schemas/fabric"
VISUAL = f"{SCHEMA}/item/report/definition/visualContainer/2.13.0/schema.json"
EXAMPLE_FOLDER = r"C:\path\to\revenue-leakage-analysis\data\processed"
W, H, M = 1280, 720, 20  # page size and margin

INK, INK2, LINE, PAPER = "#252423", "#605E5C", "#E1DFDD", "#F3F2F1"
YEAR1, YEAR2 = "#8A8886", "#1F6E4B"
LOSS, WARN, GAIN = "#A4262C", "#C27C0E", "#1F6E4B"

# ---------------------------------------------------------------- model
TABLES = {
    "Sales": ("report_sales", {"Invoice": "string", "Date": "dateTime", "Customer ID": "int64", "Product code": "string",
                               "Country": "string", "Line type": "string", "Quick reversal": "boolean", "Amount": "double"}),
    "Customers": ("report_customers", {"Customer ID": "int64", "Customer": "string", "Customer country": "string", "Last order": "dateTime",
                                       "Customer group": "string", "Group order": "int64", "Year 1 size": "string", "Size order": "int64",
                                       "Year 1 orders": "string", "Orders order": "int64"}),
    "Products": ("report_products", {"Product code": "string", "Product": "string"}),
    "Countries": ("report_countries", {"Country": "string"}),
    "Dates": ("report_dates", {"Date": "dateTime", "Business year": "string", "Month": "string", "Month order": "int64"}),
    "Warning sign": ("report_warning", {"Checked": "string", "Quiet for": "string", "Quiet order": "int64", "Customers": "int64", "Stopped": "int64"}),
    "Shrinking accounts": ("report_shrinking", {"Priority": "int64", "Customer": "string", "Country": "string", "Year 1": "double",
                                                "Year 2": "double", "Fall": "double", "Last order": "dateTime",
                                                "Days quiet": "int64", "Call": "string"}),
    "Quiet customers": ("report_quiet", {"Priority": "int64", "Customer": "string", "Country": "string", "Last 12 months": "double",
                                         "Last order": "dateTime", "Days quiet": "int64", "Usual gap": "int64"}),
}
SORT_BY = {("Customers", "Customer group"): "Group order", ("Customers", "Year 1 size"): "Size order",
           ("Customers", "Year 1 orders"): "Orders order", ("Dates", "Month"): "Month order", ("Warning sign", "Quiet for"): "Quiet order"}
HIDDEN = {"Group order", "Size order", "Orders order", "Month order", "Quiet order"}
KEYS = {("Customers", "Customer ID"), ("Products", "Product code"), ("Countries", "Country"), ("Dates", "Date")}
RELATIONSHIPS = [("Customer ID", "Customers"), ("Product code", "Products"), ("Country", "Countries"), ("Date", "Dates")]

# Scaling commas must sit just before the decimal point, or Power BI ignores them.
GBP_M, GBP_K, PCT, INT = '£0,,.00"m";-£0,,.00"m"', '£#,0,.0"k";-£#,0,.0"k"', "0.0%", "#,0"
SIGNED_PCT, SIGNED_K, SIGNED_M = "+0.0%;-0.0%;0.0%", '+£#,0,.0"k";-£#,0,.0"k"', '+£0,,.00"m";-£0,,.00"m"'
MEASURES = {
    "Net revenue": ("SUM ( Sales[Amount] )", GBP_M),
    "Revenue Year 1": ('CALCULATE ( [Net revenue], Dates[Business year] = "Year 1" )', GBP_M),
    "Revenue Year 2": ('CALCULATE ( [Net revenue], Dates[Business year] = "Year 2" )', GBP_M),
    "Change": ("[Revenue Year 2] - [Revenue Year 1]", SIGNED_K),
    "Change in revenue": ("[Change]", SIGNED_M),
    "Change %": ("DIVIDE ( [Change], [Revenue Year 1] )", SIGNED_PCT),
    "Fall": ("- [Change]", GBP_M),
    # Orders undone within 24 hours are not counted as orders or as cancellations.
    "Orders": ('CALCULATE ( DISTINCTCOUNT ( Sales[Invoice] ), Sales[Line type] = "sale", Sales[Quick reversal] = FALSE () )', INT),
    "Order value": ('DIVIDE ( CALCULATE ( [Net revenue], Sales[Line type] = "sale", Sales[Quick reversal] = FALSE () ), [Orders] )', "£#,0"),
    "Cancelled": ('- CALCULATE ( [Net revenue], Sales[Line type] = "cancellation", Sales[Quick reversal] = FALSE () )', GBP_K),
    "Cancellation rate": ('DIVIDE ( [Cancelled], CALCULATE ( [Net revenue], Sales[Line type] = "sale", Sales[Quick reversal] = FALSE () ) )', PCT),
    "Orders Year 2": ('CALCULATE ( [Orders], Dates[Business year] = "Year 2" )', INT),
    "Order value Year 2": ('CALCULATE ( [Order value], Dates[Business year] = "Year 2" )', "£#,0"),
    "Cancellation rate Year 2": ('CALCULATE ( [Cancellation rate], Dates[Business year] = "Year 2" )', PCT),
    "Cancellation rate, both years": ('CALCULATE ( [Cancellation rate], Dates[Business year] IN { "Year 1", "Year 2" } )', PCT),
    "Customer count": ("CALCULATE ( DISTINCTCOUNT ( Sales[Customer ID] ), KEEPFILTERS ( Customers[Customer ID] > 0 ) )", INT),
    "Year 1 customers": ('CALCULATE ( [Customer count], KEEPFILTERS ( Customers[Customer group] IN { "Lost", "Shrinking", "Growing" } ) )', INT),
    "Lost customers": ('CALCULATE ( [Customer count], KEEPFILTERS ( Customers[Customer group] = "Lost" ) )', INT),
    "Lost %": ("DIVIDE ( [Lost customers], [Year 1 customers] )", "0%"),
    "Stopped ordering %": ("DIVIDE ( SUM ( 'Warning sign'[Stopped] ), SUM ( 'Warning sign'[Customers] ) )", "0%"),
    # Small markets are left blank so that the chart shows only countries that matter.
    "Change, larger countries": ("IF ( MAX ( [Revenue Year 1], [Revenue Year 2] ) >= 20000, [Change] )", SIGNED_K),
    "Rate, larger countries": ('IF ( CALCULATE ( [Net revenue], Sales[Line type] = "sale", Dates[Business year] IN { "Year 1", "Year 2" } ) >= 50000, [Cancellation rate, both years] )', PCT),
    "Change colour": (f'IF ( [Change] < 0, "{LOSS}", "{GAIN}" )', None),
    "Revenue note": ('"Year 1: " & FORMAT ( [Revenue Year 1] / 1000000, "£0.00" ) & "m" & " (" & FORMAT ( [Change %], "+0.0%;-0.0%" ) & ")"', None),
    "Orders note": ('VAR a = CALCULATE ( [Orders], Dates[Business year] = "Year 1" ) RETURN "Year 1: " & FORMAT ( a, "#,0" ) & " (" & FORMAT ( DIVIDE ( [Orders Year 2] - a, a ), "+0.0%;-0.0%" ) & ")"', None),
    "Order value note": ('VAR a = CALCULATE ( [Order value], Dates[Business year] = "Year 1" ) RETURN "Year 1: " & FORMAT ( a, "£#,0" ) & " (" & FORMAT ( DIVIDE ( [Order value Year 2] - a, a ), "+0.0%;-0.0%" ) & ")"', None),
    "Cancellation note": ('"Year 1: " & FORMAT ( CALCULATE ( [Cancellation rate], Dates[Business year] = "Year 1" ), "0.0%" ) & ", corrections left out"', None),
    "Lost note": ('FORMAT ( [Lost %], "0%" ) & " of " & FORMAT ( [Year 1 customers], "#,0" ) & " Year 1 customers"', None),
    "Total fall": ("SUM ( 'Shrinking accounts'[Fall] )", GBP_K),
    "Quiet revenue": ("SUM ( 'Quiet customers'[Last 12 months] )", GBP_K),
}


def model(data_folder: str) -> dict:
    m_type = {"string": "type text", "dateTime": "type date", "int64": "Int64.Type", "double": "type number", "boolean": "type logical"}
    tables = []
    for name, (file, cols) in TABLES.items():
        types = ", ".join(f'{{"{c}", {m_type[t]}}}' for c, t in cols.items())
        columns = []
        for c, t in cols.items():
            col_ = {"name": c, "dataType": t, "sourceColumn": c, "summarizeBy": "none"}
            if t == "dateTime":
                col_["formatString"] = "d mmm yyyy"
            if t == "double":
                col_["formatString"] = GBP_K
            if (name, c) in SORT_BY:
                col_["sortByColumn"] = SORT_BY[name, c]
            if c in HIDDEN:
                col_["isHidden"] = True
            if (name, c) in KEYS:
                col_["isKey"] = True
            columns.append(col_)
        table = {"name": name, "columns": columns, "partitions": [{"name": name, "mode": "import", "source": {"type": "m", "expression": [
            "let",
            f'    Source = Parquet.Document(File.Contents(DataFolder & "\\{file}.parquet")),',
            f"    Typed = Table.TransformColumnTypes(Source, {{{types}}})",
            "in",
            "    Typed"]}}]}
        if name == "Dates":
            table["dataCategory"] = "Time"
        if name == "Sales":
            table["measures"] = [{"name": n, "expression": e, **({"formatString": f} if f else {})} for n, (e, f) in MEASURES.items()]
        tables.append(table)
    return {"compatibilityLevel": 1567, "model": {
        "culture": "en-GB", "sourceQueryCulture": "en-GB", "defaultPowerBIDataSourceVersion": "powerBI_V3",
        "dataAccessOptions": {"legacyRedirects": True, "returnErrorValuesAsNull": True},
        "tables": tables,
        "relationships": [{"name": f"Sales_{t}", "fromTable": "Sales", "fromColumn": c, "toTable": t, "toColumn": c} for c, t in RELATIONSHIPS],
        "expressions": [{"name": "DataFolder", "kind": "m",
                         "expression": f'"{data_folder}" meta [IsParameterQuery = true, Type = "Text", IsParameterQueryRequired = true]'}],
        "annotations": [{"name": "__PBI_TimeIntelligenceEnabled", "value": "0"}]}}


# ---------------------------------------------------------------- report helpers
def lit(v):
    if isinstance(v, bool):
        s = str(v).lower()
    elif isinstance(v, (int, float)):
        s = f"{v}D"
    else:
        s = "'" + v.replace("'", "''") + "'"
    return {"expr": {"Literal": {"Value": s}}}


def paint(hex_):
    return {"solid": {"color": lit(hex_)}}


def field(ref):
    """'Table.Column' for a column, a bare name for a measure."""
    if ref in MEASURES:
        return {"Measure": {"Expression": {"SourceRef": {"Entity": "Sales"}}, "Property": ref}}
    table, column = ref.split(".", 1)
    return {"Column": {"Expression": {"SourceRef": {"Entity": table}}, "Property": column}}


def query_ref(ref):
    return f"Sales.{ref}" if ref in MEASURES else ref


def proj(ref, label=None, fmt=None):
    p = {"field": field(ref), "queryRef": query_ref(ref), "nativeQueryRef": ref.split(".", 1)[-1] if ref not in MEASURES else ref}
    if label:
        p["displayName"] = label
    if fmt:
        p["format"] = fmt
    return p


def props(**kw):
    return [{"properties": {k: (lit(v) if isinstance(v, (bool, int, float, str)) else v) for k, v in kw.items()}}]


def title(text):
    return {"title": props(show=True, text=text, fontSize=11, fontColor=paint(INK), titleWrap=True)}


def only(name, ref, values):
    table, column = ref.split(".", 1)
    return {"name": name, "field": field(ref), "type": "Categorical", "howCreated": "User", "filter": {
        "Version": 2, "From": [{"Name": "t", "Entity": table, "Type": 0}],
        "Where": [{"Condition": {"In": {
            "Expressions": [{"Column": {"Expression": {"SourceRef": {"Source": "t"}}, "Property": column}}],
            "Values": [[{"Literal": lit(v)["expr"]["Literal"]}] for v in values]}}}]}}


def colour_for(ref, value, hex_):
    return {"properties": {"fill": paint(hex_)}, "selector": {"data": [{"scopeId": {"Comparison": {
        "ComparisonKind": 0, "Left": field(ref), "Right": {"Literal": lit(value)["expr"]["Literal"]}}}}]}}


def colour_measure(measure, hex_):
    return {"properties": {"fill": paint(hex_)}, "selector": {"metadata": query_ref(measure)}}


NO_FRAME = {"border": props(show=False), "background": props(show=False), "title": props(show=False)}


class Page:
    def __init__(self, name, display, heading, sub):
        self.name, self.display, self.visuals = name, display, []
        self.add("heading", M, 10, 900, 62, {"visualType": "textbox", "objects": {"general": [{"properties": {"paragraphs": [
            {"textRuns": [{"value": heading, "textStyle": {"fontFamily": "Segoe UI Semibold", "fontSize": "18pt", "color": INK}}]},
            {"textRuns": [{"value": sub, "textStyle": {"fontFamily": "Segoe UI", "fontSize": "10pt", "color": INK2}}]}]}}]},
            "visualContainerObjects": NO_FRAME})

    def add(self, name, x, y, w, h, visual, filters=None):
        n = len(self.visuals)
        v = {"$schema": VISUAL, "name": f"{self.name}_{name}",
             "position": {"x": x, "y": y, "z": n * 1000, "width": w, "height": h, "tabOrder": n * 1000}, "visual": visual}
        if filters:
            v["filterConfig"] = {"filters": filters}
        self.visuals.append(v)

    def slicer(self, ref, label):
        self.add("slicer", W - M - 220, 4, 220, 72, {
            "visualType": "slicer", "query": {"queryState": {"Values": {"projections": [proj(ref, label)]}}},
            "objects": {"data": props(mode="Dropdown"), "header": props(show=False)}, "visualContainerObjects": title(label)})

    def tile(self, name, x, y, w, label, value, note):
        """A headline figure with its comparison underneath."""
        def card(ref, size, ink):
            return {"visualType": "card", "query": {"queryState": {"Values": {"projections": [proj(ref)]}}},
                    "objects": {"labels": props(fontSize=size, color=paint(ink), labelDisplayUnits=1),
                                "categoryLabels": props(show=False)}}
        top = card(value, 22, INK)
        top["visualContainerObjects"] = {**title(label), "border": props(show=False)}
        self.add(name, x, y, w, 72, top)
        low = card(note, 9, INK2)
        low["visualContainerObjects"] = {"title": props(show=False), "border": props(show=False), "padding": props(top=0, bottom=6, left=8, right=8)}
        self.add(f"{name}_note", x, y + 72, w, 26, low)

    def note(self, name, x, y, w, h, lines):
        self.add(name, x, y, w, h, {"visualType": "textbox", "objects": {"general": [{"properties": {"paragraphs": [
            {"textRuns": [{"value": t, "textStyle": {"fontFamily": "Segoe UI Semibold" if bold else "Segoe UI", "fontSize": "10pt", "color": INK}}]}
            for t, bold in lines]}}]}, "visualContainerObjects": {"title": props(show=False)}})


def chart(kind, heading, category, values, series=None, objects=None, sort=None, direction="Ascending"):
    state = {"Category": {"projections": [proj(*category)]}, "Y": {"projections": [proj(*v) for v in values]}}
    if series:
        state["Series"] = {"projections": [proj(series)]}
    query = {"queryState": state}
    if sort:
        query["sortDefinition"] = {"sort": [{"field": field(sort), "direction": direction}], "isDefaultSort": False}
    base = {"categoryAxis": props(showAxisTitle=False), "valueAxis": props(showAxisTitle=False, gridlineColor=paint(LINE)),
            "legend": props(show=len(values) > 1 or bool(series), position="Top", showTitle=False)}
    return {"visualType": kind, "query": query, "objects": {**base, **(objects or {})}, "visualContainerObjects": title(heading)}


def table(heading, columns, sort, direction="Ascending", totals=False):
    """columns: (field, heading, width) and optionally a number format for this table only."""
    ps = [proj(c[0], c[1], c[3] if len(c) > 3 else None) for c in columns]
    return {"visualType": "tableEx",
            "query": {"queryState": {"Values": {"projections": ps}},
                      "sortDefinition": {"sort": [{"field": field(sort), "direction": direction}], "isDefaultSort": False}},
            "objects": {"columnWidth": [{"properties": {"value": lit(float(w))}, "selector": {"metadata": p["queryRef"]}} for p, (_, _, w, *_) in zip(ps, columns)],
                        "total": props(totals=totals), "grid": props(gridHorizontal=True, gridHorizontalColor=paint(LINE), rowPadding=3),
                        "columnHeaders": props(wordWrap=True, fontColor=paint(INK), backColor=paint(PAPER)), "values": props(fontColorPrimary=paint(INK), backColorSecondary=paint("#FFFFFF"))},
            "visualContainerObjects": title(heading)}


LABELS = {"labels": props(show=True, color=paint(INK), fontSize=9, labelDisplayUnits=1)}
LABELS_OUTSIDE = {"labels": props(show=True, color=paint(INK), fontSize=9, labelDisplayUnits=1, labelPosition="OutsideEnd")}
LABELS_INSIDE = {"labels": props(show=True, color=paint("#FFFFFF"), fontSize=9, labelDisplayUnits=1)}
G = "Customers.Customer group"


def overview():
    p = Page("overview", "Overview", "Revenue looks steady, but Year 1's customers spent 20% less",
             "Year 1: Dec 2009 to Nov 2010. Year 2: Dec 2010 to Nov 2011. Product revenue after cancellations.")
    p.slicer("Countries.Country", "Country")
    w = (W - 2 * M - 4 * 10) / 5
    for i, t in enumerate([("Net revenue, Year 2", "Revenue Year 2", "Revenue note"), ("Orders, Year 2", "Orders Year 2", "Orders note"),
                           ("Average order, Year 2", "Order value Year 2", "Order value note"),
                           ("Cancelled, Year 2", "Cancellation rate Year 2", "Cancellation note"), ("Customers lost", "Lost customers", "Lost note")]):
        p.tile(f"kpi{i}", M + i * (w + 10), 82, w, *t)
    p.add("months", M, 190, 610, 510, chart("lineChart", "Net revenue by month", ("Dates.Month", "Month"),
          [("Revenue Year 1", "Year 1", GBP_K), ("Revenue Year 2", "Year 2", GBP_K)], sort="Dates.Month", objects={
              "dataPoint": [colour_measure("Revenue Year 1", YEAR1), colour_measure("Revenue Year 2", YEAR2)],
              "lineStyles": props(strokeWidth=2, showMarker=False),
              "valueAxis": props(showAxisTitle=False, gridlineColor=paint(LINE), start=0, labelDisplayUnits=1)}))
    p.add("bridge", 640, 190, W - M - 640, 510, {
        "visualType": "waterfallChart",
        "query": {"queryState": {"Category": {"projections": [proj(G, "Customer group")]}, "Y": {"projections": [proj("Change in revenue", "Change")]}},
                  "sortDefinition": {"sort": [{"field": field(G), "direction": "Ascending"}], "isDefaultSort": False}},
        "objects": {"sentimentColors": props(increaseFill=paint(GAIN), decreaseFill=paint(LOSS), totalFill=paint(INK2)),
                    "labels": props(show=True, color=paint(INK), fontSize=9, labelDisplayUnits=1),
                    "legend": props(show=False), "categoryAxis": props(showAxisTitle=False), "valueAxis": props(show=False)},
        "visualContainerObjects": title("What changed net revenue from Year 1 to Year 2, by customer group")})
    return p


def customers():
    p = Page("customers", "Customers", "Half the loss is customers who stopped, half is customers buying less",
             "Shrinking customers bought in both years but spent less in Year 2. 383 of the 1,587 had stopped ordering by June 2011.")
    p.slicer("Countries.Country", "Country")
    hw = (W - 2 * M - 10) / 2
    p.add("size", M, 82, hw, 300, chart("barChart", "Revenue lost, by how much the customer spent in Year 1", ("Customers.Year 1 size", "Size"),
          [("Fall", "Revenue lost")], series=G, sort="Customers.Year 1 size", objects={
              "dataPoint": [colour_for(G, "Lost", LOSS), colour_for(G, "Shrinking", WARN)], **LABELS_INSIDE,
              "valueAxis": props(show=False)}), [only("f_size", G, ["Lost", "Shrinking"])])
    p.add("orders", M + hw + 10, 82, hw, 300, chart("clusteredColumnChart", "Share of customers lost, by number of orders in Year 1",
          ("Customers.Year 1 orders", "Orders"), [("Lost %", "Lost")], sort="Customers.Year 1 orders", objects={
              "dataPoint": props(fill=paint(LOSS)), **LABELS, "valueAxis": props(show=False)}),
          [only("f_orders", "Customers.Year 1 orders", ["1 order", "2 orders", "3 to 5", "6 or more"])])
    p.add("warning", M, 392, hw, 308, chart("clusteredColumnChart", "Warning sign: share who then stopped for 6 months, by time quiet against own usual gap (all countries)",
          ("Warning sign.Quiet for", "Quiet for"), [("Stopped ordering %", "Stopped")], series="Warning sign.Checked", sort="Warning sign.Quiet for", objects={
              "dataPoint": [colour_for("Warning sign.Checked", "From December 2010", YEAR1), colour_for("Warning sign.Checked", "From June 2011", YEAR2)],
              **LABELS, "valueAxis": props(show=False)}))
    p.add("groups", M + hw + 10, 392, hw, 308, table("Customer groups in numbers", [
        (G, "Group", 180), ("Customer count", "Customers", 90), ("Revenue Year 1", "Year 1", 100, GBP_K), ("Revenue Year 2", "Year 2", 100, GBP_K), ("Change", "Change", 110)],
        sort=G, totals=True))
    return p


def places():
    p = Page("places", "Products and countries", "A few accounts explain the falls in Ireland and Denmark",
             "Click a country or a product to see which customers are behind the change.")
    p.slicer(G, "Customer group")
    p.add("countries", M, 82, 400, 618, chart("barChart", "Change in revenue, countries with £20k or more a year", ("Countries.Country", "Country"),
          [("Change, larger countries", "Change")], sort="Change, larger countries", objects={
              "dataPoint": [{"properties": {"fill": {"solid": {"color": {"expr": field("Change colour")}}}},
                             "selector": {"data": [{"dataViewWildcard": {"matchingOption": 1}}]}}], **LABELS, "valueAxis": props(show=False)}))
    p.add("products", 430, 82, 500, 618, table("Products, largest fall first", [
        ("Products.Product", "Product", 260), ("Revenue Year 1", "Year 1", 65, GBP_K), ("Revenue Year 2", "Year 2", 65, GBP_K), ("Change", "Change", 70)], sort="Change"))
    p.add("accounts", 940, 82, W - M - 940, 304, table("Customers, largest fall first", [
        ("Customers.Customer", "Customer", 105), (G, "Group", 90), ("Change", "Change", 75)], sort="Change"))
    p.add("cancel", 940, 396, W - M - 940, 304, chart("barChart", "Cancelled share of sales, both years, countries with £50k or more",
          ("Countries.Country", "Country"), [("Rate, larger countries", "Cancelled")], sort="Rate, larger countries", direction="Descending", objects={
              "dataPoint": props(fill=paint(INK2)), **LABELS_OUTSIDE, "valueAxis": props(show=False)}))
    return p


def contact():
    p = Page("contact", "Who to contact", "Call large accounts that fell and went quiet, then test a win-back campaign",
             "Prepared from orders up to 9 December 2011.")
    p.add("shrinking", M, 82, 610, 500, table("First: 25 large accounts whose spending fell most", [
        ("Shrinking accounts.Priority", "#", 32), ("Shrinking accounts.Call", "Call", 42), ("Shrinking accounts.Customer", "Customer", 64), ("Shrinking accounts.Country", "Country", 104),
        ("Shrinking accounts.Year 1", "Year 1", 70), ("Shrinking accounts.Year 2", "Year 2", 70), ("Shrinking accounts.Fall", "Fall", 65),
        ("Shrinking accounts.Last order", "Last order", 80), ("Shrinking accounts.Days quiet", "Days quiet", 45)], sort="Shrinking accounts.Priority"))
    p.add("quiet", 640, 82, W - M - 640, 500, table("Second: 100 customers who have gone quiet", [
        ("Quiet customers.Priority", "#", 35), ("Quiet customers.Customer", "Customer", 80), ("Quiet customers.Country", "Country", 120),
        ("Quiet customers.Last 12 months", "Last 12 months", 95), ("Quiet customers.Last order", "Last order", 90),
        ("Quiet customers.Days quiet", "Days quiet", 70), ("Quiet customers.Usual gap", "Usual gap (days)", 75)], sort="Quiet customers.Priority"))
    p.note("why_first", M, 592, 610, 108, [
        ("The seven marked First fell and have been quiet for over 90 days.", True),
        ("The 25 spent £605k less in total, but calls would not win all of it back.", False),
        ("In an earlier test, 11 of the 25 largest falls recovered fully within six months.", False)])
    p.note("why_second", 640, 592, W - M - 640, 108, [
        ("They spent £229k in their last 12 months. A campaign might recover £8k to £32k a year.", True),
        ("That assumes 5% to 20% of the revenue likely to go missing is won back.", False),
        ("When the same rule was tried a year earlier, 45% never came back; 55% did, with no campaign on record.", False)])
    return p


THEME = {
    "name": NAME, "dataColors": [YEAR2, YEAR1, WARN, LOSS, "#6FAF8E", INK2], "background": "#FFFFFF", "foreground": INK, "tableAccent": YEAR2,
    "good": GAIN, "neutral": WARN, "bad": LOSS,
    "textClasses": {"label": {"fontFace": "Segoe UI", "fontSize": 9, "color": INK2}, "title": {"fontFace": "Segoe UI Semibold", "fontSize": 11, "color": INK},
                    "header": {"fontFace": "Segoe UI Semibold", "fontSize": 11, "color": INK}, "callout": {"fontFace": "Segoe UI Semibold", "fontSize": 22, "color": INK}},
    "visualStyles": {"*": {"*": {"background": [{"show": True, "color": {"solid": {"color": "#FFFFFF"}}, "transparency": 0}],
                                 "border": [{"show": True, "color": {"solid": {"color": LINE}}, "radius": 0}],
                                 "padding": [{"top": 6, "bottom": 6, "left": 8, "right": 8}]}},
                     "page": {"*": {"background": [{"color": {"solid": {"color": PAPER}}, "transparency": 0}]}}}}


# ---------------------------------------------------------------- files
def write(path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")


def write_report(out, data_folder):
    sm, rp = out / f"{NAME}.SemanticModel", out / f"{NAME}.Report"
    for d in (sm, rp):
        if d.exists():
            shutil.rmtree(d)
    write(out / f"{NAME}.pbip", {"$schema": f"{SCHEMA}/pbip/pbipProperties/1.0.0/schema.json", "version": "1.0",
                                 "artifacts": [{"report": {"path": rp.name}}], "settings": {"enableAutoRecovery": True}})
    for folder, kind in ((sm, "SemanticModel"), (rp, "Report")):
        write(folder / ".platform", {"$schema": f"{SCHEMA}/gitIntegration/platformProperties/2.0.0/schema.json",
                                     "metadata": {"type": kind, "displayName": NAME},
                                     "config": {"version": "2.0", "logicalId": str(uuid.uuid5(uuid.NAMESPACE_URL, f"revenue-leakage/{kind}"))}})
    write(sm / "definition.pbism", {"$schema": f"{SCHEMA}/item/semanticModel/definitionProperties/1.0.0/schema.json", "version": "4.2", "settings": {}})
    write(sm / "model.bim", model(data_folder))
    write(rp / "definition.pbir", {"$schema": f"{SCHEMA}/item/report/definitionProperties/2.0.0/schema.json", "version": "4.0",
                                   "datasetReference": {"byPath": {"path": f"../{sm.name}"}}})
    d = rp / "definition"
    write(d / "version.json", {"$schema": f"{SCHEMA}/item/report/definition/versionMetadata/1.0.0/schema.json", "version": "2.0.0"})
    write(rp / "StaticResources" / "RegisteredResources" / f"{NAME}.json", THEME)
    write(d / "report.json", {
        "$schema": f"{SCHEMA}/item/report/definition/report/3.3.0/schema.json",
        "themeCollection": {"customTheme": {"name": f"{NAME}.json", "type": "RegisteredResources",
                                            "reportVersionAtImport": {"visual": "2.13.0", "report": "3.3.0", "page": "2.1.0"}}},
        "resourcePackages": [{"name": "RegisteredResources", "type": "RegisteredResources",
                              "items": [{"name": f"{NAME}.json", "path": f"{NAME}.json", "type": "CustomTheme"}]}],
        "settings": {"useStylableVisualContainerHeader": True, "defaultDrillFilterOtherVisuals": True}})
    pages = [overview(), customers(), places(), contact()]
    write(d / "pages" / "pages.json", {"$schema": f"{SCHEMA}/item/report/definition/pagesMetadata/1.1.0/schema.json",
                                       "pageOrder": [p.name for p in pages], "activePageName": pages[0].name})
    for p in pages:
        write(d / "pages" / p.name / "page.json", {"$schema": f"{SCHEMA}/item/report/definition/page/2.1.0/schema.json", "name": p.name,
                                                   "displayName": p.display, "displayOption": "FitToPage", "height": H, "width": W})
        for v in p.visuals:
            write(d / "pages" / p.name / "visuals" / v["name"] / "visual.json", v)
    return sum(len(p.visuals) for p in pages)


def export_tables():
    con = duckdb.connect("data/processed/retail.duckdb")
    con.execute(Path("sql/06_report_tables.sql").read_text(encoding="utf-8"))
    for file, cols in TABLES.values():
        select = ", ".join(f'"{c}"' for c in cols)
        con.execute(f"COPY (SELECT {select} FROM {file}) TO 'data/processed/{file}.parquet' (FORMAT parquet)")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, default=ROOT / "dashboard")
    ap.add_argument("--data-folder", default=EXAMPLE_FOLDER)
    args = ap.parse_args()
    os.chdir(ROOT)
    export_tables()
    print(f"{NAME}.pbip: 4 pages, {write_report(args.out.resolve(), args.data_folder)} visuals")
