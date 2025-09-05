package models

type PolygonTreasuryYield struct {
	Date           string  `json:"date"`
	Yield1Month    float64 `json:"yield_1_month"`
	Yield3Month    float64 `json:"yield_3_month"`
	Yield1Year     float64 `json:"yield_1_year"`
	Yield2Year     float64 `json:"yield_2_year"`
	Yield5Year     float64 `json:"yield_5_year"`
	Yield10Year    float64 `json:"yield_10_year"`
	Yield30Year    float64 `json:"yield_30_year"`
}

type PolygonTreasuryResponse struct {
	Results []PolygonTreasuryYield `json:"results"`
	Status  string                 `json:"status"`
	Count   int                    `json:"count"`
}