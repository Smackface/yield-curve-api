package utils

import "math"

type MaturityPoint struct {
	Years float64
	Label string
}

var TreasuryMaturities = []MaturityPoint{
	{0.25, "3M"},
	{2.0, "2Y"},
	{5.0, "5Y"},
	{10.0, "10Y"},
	{30.0, "30Y"},
}

func CalculateXCoordinate(years float64, minYears float64, maxYears float64, chartWidth float64) float64 {
	if maxYears <= minYears {
		return 0
	}
	return (years - minYears) / (maxYears - minYears) * chartWidth
}

func CalculateYCoordinate(yield float64, minYield float64, maxYield float64, chartHeight float64) float64 {
	if maxYield <= minYield {
		return chartHeight / 2
	}
	return chartHeight - ((yield - minYield) / (maxYield - minYield) * chartHeight)
}

func GetYieldBounds(yields []float64) (float64, float64) {
	if len(yields) == 0 {
		return 0, 10
	}
	
	minYield := yields[0]
	maxYield := yields[0]
	
	for _, yield := range yields {
		minYield = math.Min(minYield, yield)
		maxYield = math.Max(maxYield, yield)
	}
	
	padding := (maxYield - minYield) * 0.1
	if padding == 0 {
		padding = 0.5
	}
	
	return minYield - padding, maxYield + padding
}