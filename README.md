# Yield Curve API

A Go-based REST API for fetching US Treasury yield curve data, deployable to AWS Lambda using CDK.

## Features

- Real-time US Treasury yield data via Polygon API
- Chart-ready coordinate transformation for front-end frameworks
- AWS Lambda deployment with API Gateway
- CORS support for web applications

## API Endpoints

- `GET /health` - Health check
- `GET /api/v1/yieldcurve` - Current yield curve with coordinates

## Local Development

### Prerequisites

- Go 1.24+
- Node.js 18+ (for CDK deployment)
- AWS CLI configured
- Polygon API key

### Setup

1. Clone and navigate to the project:
```bash
git clone <repo-url>
cd yield-curve-project
```

2. Create `.env` file:
```bash
cp .env.example .env
# Edit .env and add your POLYGON_API_KEY
```

3. Install dependencies:
```bash
go mod tidy
```

4. Run locally:
```bash
go run main.go
```

API will be available at: `http://localhost:8080`

## AWS Deployment

### Prerequisites

- AWS CLI configured with appropriate permissions
- Node.js and npm installed
- PowerShell (for deployment script)

### Deploy to AWS Lambda

**Option 1: Quick Deploy (2 scripts)**
```powershell
# Builds and deploys in one command
.\quick-deploy.ps1

# With custom profile/region
.\quick-deploy.ps1 -Profile myprofile -Region us-west-2
```

**Option 2: Manual Steps**
```powershell
# Step 1: Build Lambda function
.\build-lambda.ps1

# Step 2: Deploy to AWS
.\deploy.ps1 -SkipBuild

# Or deploy with build included
.\deploy.ps1
```

The deployment will:

1. ✅ Check prerequisites (AWS CLI, Node.js, Go, CDK)
2. ✅ Load environment variables from `.env` file
3. ✅ Build the Lambda function binary
4. ✅ Install CDK dependencies and deploy infrastructure
5. ✅ Wait 10 seconds and test health endpoint automatically
6. ✅ Output all API Gateway URLs for immediate testing

### Manual Deployment Steps

If you prefer to deploy manually:

1. Build Lambda function:
```powershell
.\build-lambda.ps1
```

2. Deploy with CDK:
```bash
cd infrastructure
npm install
npm run build
npx cdk bootstrap  # First time only
npx cdk deploy
```

## Project Structure

```
├── api/                    # Go API code
│   ├── config/            # Configuration
│   ├── handlers/          # HTTP handlers
│   ├── middleware/        # HTTP middleware
│   ├── models/            # Data models
│   ├── services/          # External services
│   └── utils/             # Utilities
├── lambda/                # Lambda-specific code
│   ├── main.go           # Lambda handler
│   ├── function.zip      # Deployment package (generated)
│   └── bootstrap         # Lambda binary (generated)
├── infrastructure/        # AWS CDK code
│   ├── bin/              # CDK app entry point
│   ├── lib/              # CDK stacks
│   └── package.json      # Node.js dependencies
├── main.go               # Local server entry point
├── build-lambda.ps1      # Lambda build script
├── deploy.ps1            # Deployment script
└── .env                  # Environment variables
```

## API Response Format

The `/api/v1/yieldcurve` endpoint returns chart-ready data:

```json
{
  "data": {
    "timestamp": "2025-01-15T00:00:00Z",
    "points": [
      {
        "x": 0,
        "y": 45.2,
        "label": "3M",
        "yield": 5.25
      }
    ],
    "bounds": {
      "min_x": 0,
      "max_x": 100,
      "min_y": 0,
      "max_y": 100,
      "min_yield": 3.91,
      "max_yield": 5.59
    }
  }
}
```

## Environment Variables

- `PORT` - Server port (default: 8080)
- `POLYGON_API_KEY` - Required for fetching treasury data

## License

MIT License