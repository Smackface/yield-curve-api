package main

import (
	"log"
	"net/http"

	"github.com/gorilla/mux"
	"github.com/smackface/yield-curve-project/api/handlers"
	"github.com/smackface/yield-curve-project/api/middleware"
)

func main() {
	r := mux.NewRouter()
	
	// Apply middleware
	r.Use(middleware.Logger)
	r.Use(middleware.CORS)
	
	// API routes
	api := r.PathPrefix("/api/v1").Subrouter()
	
	// Register handlers
	handlers.RegisterRoutes(api)
	
	log.Println("Server starting on :8080")
	log.Fatal(http.ListenAndServe(":8080", r))
}