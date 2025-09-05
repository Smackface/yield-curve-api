import * as cdk from 'aws-cdk-lib';
import * as lambda from 'aws-cdk-lib/aws-lambda';
import * as apigateway from 'aws-cdk-lib/aws-apigateway';
import * as logs from 'aws-cdk-lib/aws-logs';
import * as path from 'path';
import { Construct } from 'constructs';

export class YieldCurveStack extends cdk.Stack {
  constructor(scope: Construct, id: string, props?: cdk.StackProps) {
    super(scope, id, props);

    // Lambda function
    const yieldCurveFunction = new lambda.Function(this, 'YieldCurveFunction', {
      runtime: lambda.Runtime.PROVIDED_AL2023,
      handler: 'bootstrap',
      code: lambda.Code.fromAsset(path.join('..', 'lambda', 'function.zip')),
      timeout: cdk.Duration.seconds(30),
      memorySize: 256,
      environment: {
        POLYGON_API_KEY: process.env.POLYGON_API_KEY || '',
        PORT: '8080',
      },
      logRetention: logs.RetentionDays.ONE_WEEK,
      description: 'Yield Curve API Lambda Function',
    });

    // API Gateway
    const api = new apigateway.LambdaRestApi(this, 'YieldCurveApi', {
      handler: yieldCurveFunction,
      proxy: true,
      restApiName: 'Yield Curve API',
      description: 'API for fetching US Treasury yield curve data',
      defaultCorsPreflightOptions: {
        allowOrigins: apigateway.Cors.ALL_ORIGINS,
        allowMethods: apigateway.Cors.ALL_METHODS,
        allowHeaders: ['Content-Type', 'X-Amz-Date', 'Authorization', 'X-Api-Key'],
      },
      deployOptions: {
        stageName: 'prod',
        loggingLevel: apigateway.MethodLoggingLevel.INFO,
        dataTraceEnabled: true,
        metricsEnabled: true,
      },
    });

    // Note: API Gateway throttling can be configured via AWS Console or CLI
    // The CDK LambdaRestApi construct doesn't directly support throttling configuration

    // Outputs
    new cdk.CfnOutput(this, 'ApiEndpoint', {
      value: api.url,
      description: 'API Gateway endpoint URL',
    });

    new cdk.CfnOutput(this, 'LambdaFunctionName', {
      value: yieldCurveFunction.functionName,
      description: 'Lambda function name',
    });

    new cdk.CfnOutput(this, 'HealthCheckUrl', {
      value: `${api.url}health`,
      description: 'Health check endpoint',
    });

    new cdk.CfnOutput(this, 'YieldCurveUrl', {
      value: `${api.url}api/v1/yieldcurve`,
      description: 'Yield curve endpoint',
    });
  }
}