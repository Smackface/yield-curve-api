package services

import (
	"encoding/json"
	"fmt"
	"net/http"
	"time"

	"github.com/smackface/yield-curve-project/api/config"
	"github.com/smackface/yield-curve-project/api/models"
)

type PolygonService struct {
	apiKey string
	client *http.Client
}

func NewPolygonService() *PolygonService {
	cfg := config.Load()
	return &PolygonService{
		apiKey: cfg.PolygonAPIKey,
		client: &http.Client{
			Timeout: 10 * time.Second,
		},
	}
}

func (p *PolygonService) GetLatestTreasuryYields() (*models.PolygonTreasuryYield, error) {
	if p.apiKey == "" {
		return nil, fmt.Errorf("polygon API key not configured")
	}

	url := fmt.Sprintf("https://api.polygon.io/fed/v1/treasury-yields?sort=date.desc&limit=1&apiKey=%s", p.apiKey)
	
	resp, err := p.client.Get(url)
	if err != nil {
		return nil, fmt.Errorf("failed to fetch treasury yields: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("polygon API returned status %d", resp.StatusCode)
	}

	var polygonResp models.PolygonTreasuryResponse
	if err := json.NewDecoder(resp.Body).Decode(&polygonResp); err != nil {
		return nil, fmt.Errorf("failed to decode response: %w", err)
	}

	if len(polygonResp.Results) == 0 {
		return nil, fmt.Errorf("no treasury yields data available")
	}

	return &polygonResp.Results[0], nil
}