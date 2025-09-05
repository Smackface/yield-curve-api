package handlers

import (
	"net/http"
	"time"

	"github.com/smackface/yield-curve-project/api/models"
	"github.com/smackface/yield-curve-project/api/services"
	"github.com/smackface/yield-curve-project/api/utils"
)

func GetYieldCurve(w http.ResponseWriter, r *http.Request) {
	polygonService := services.NewPolygonService()
	
	treasuryData, err := polygonService.GetLatestTreasuryYields()
	if err != nil {
		utils.WriteError(w, http.StatusInternalServerError, "Failed to fetch treasury yields data")
		return
	}
	
	dataTime, err := time.Parse("2006-01-02", treasuryData.Date)
	if err != nil {
		dataTime = time.Now().UTC()
	}
	
	yields := []float64{
		treasuryData.Yield3Month,
		treasuryData.Yield2Year,
		treasuryData.Yield5Year,
		treasuryData.Yield10Year,
		treasuryData.Yield30Year,
	}
	
	minYield, maxYield := utils.GetYieldBounds(yields)
	chartWidth := 100.0
	chartHeight := 100.0
	minYears := 0.25
	maxYears := 30.0
	
	points := make([]models.YieldCurvePoint, len(utils.TreasuryMaturities))
	
	for i, maturity := range utils.TreasuryMaturities {
		x := utils.CalculateXCoordinate(maturity.Years, minYears, maxYears, chartWidth)
		y := utils.CalculateYCoordinate(yields[i], minYield, maxYield, chartHeight)
		
		points[i] = models.YieldCurvePoint{
			X:     x,
			Y:     y,
			Label: maturity.Label,
			Yield: yields[i],
		}
	}
	
	bounds := models.ChartBounds{
		MinX:     0,
		MaxX:     chartWidth,
		MinY:     0,
		MaxY:     chartHeight,
		MinYield: minYield,
		MaxYield: maxYield,
	}
	
	chartResponse := models.YieldCurveChartResponse{
		Timestamp: dataTime.UTC(),
		Points:    points,
		Bounds:    bounds,
	}
	
	response := models.YieldCurveResponse{
		Data: chartResponse,
	}
	
	utils.WriteJSON(w, http.StatusOK, response)
}