package models

import "time"

type YieldCurve struct {
	Timestamp    time.Time `json:"timestamp"`
	ThreeMonth   float64   `json:"three_month"`
	TwoYear      float64   `json:"two_year"`
	FiveYear     float64   `json:"five_year"`
	TenYear      float64   `json:"ten_year"`
	ThirtyYear   float64   `json:"thirty_year"`
}

type YieldCurvePoint struct {
	X     float64 `json:"x"`
	Y     float64 `json:"y"`
	Label string  `json:"label"`
	Yield float64 `json:"yield"`
}

type YieldCurveChartResponse struct {
	Timestamp time.Time         `json:"timestamp"`
	Points    []YieldCurvePoint `json:"points"`
	Bounds    ChartBounds       `json:"bounds"`
}

type ChartBounds struct {
	MinX     float64 `json:"min_x"`
	MaxX     float64 `json:"max_x"`
	MinY     float64 `json:"min_y"`
	MaxY     float64 `json:"max_y"`
	MinYield float64 `json:"min_yield"`
	MaxYield float64 `json:"max_yield"`
}

type YieldCurveResponse struct {
	Data YieldCurveChartResponse `json:"data"`
}