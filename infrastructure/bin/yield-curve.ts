#!/usr/bin/env node
import 'source-map-support/register';
import * as cdk from 'aws-cdk-lib';
import { YieldCurveStack } from '../lib/yield-curve-stack';

const app = new cdk.App();
new YieldCurveStack(app, 'YieldCurveStack', {
  env: {
    account: process.env.CDK_DEFAULT_ACCOUNT,
    region: process.env.CDK_DEFAULT_REGION,
  },
});