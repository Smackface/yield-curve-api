package main

import (
	"log"
	"os"

	"github.com/aws/aws-lambda-go/lambda"
	"github.com/awslabs/aws-lambda-go-api-proxy/gorillamux"
	"github.com/gorilla/mux"
	"github.com/smackface/yield-curve-project/api/handlers"
	"github.com/smackface/yield-curve-project/api/middleware"
)

var muxAdapter *gorillamux.GorillaMuxAdapter

func init() {
	log.SetOutput(os.Stdout)
	
	r := mux.NewRouter()
	
	// Apply middleware
	r.Use(middleware.Logger)
	r.Use(middleware.CORS)
	
	// API routes
	api := r.PathPrefix("/api/v1").Subrouter()
	
	// Register handlers
	handlers.RegisterRoutes(api)
	
	// Health check at root for ALB health checks
	r.HandleFunc("/health", handlers.HealthCheck).Methods("GET")
	
	muxAdapter = gorillamux.New(r)
}

func main() {
	lambda.Start(muxAdapter.Proxy)
}