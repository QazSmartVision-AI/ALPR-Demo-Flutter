import 'dart:io' show Platform;

// The sample apps' development licences. Each one is for one application ID: Android uses
// ai.qazsmartvision.alpr.demo and iOS uses ai.qazsmartvision.alpr.demo.ios (set in this project).
const _androidLicense = 'QSVL1.bGljZW5zZWU9QUxQUiBEZW1vIChBbmRyb2lkKQpwcm9kdWN0PWxwcgpwbGF0Zm9ybT1hbmRyb2lkCmFwcD1haS5xYXpzbWFydHZpc2lvbi5hbHByLmRlbW8KZXhwaXJlcz0yMDI3LTEyLTMxCg==.hkFgDKQev+GMwx6Vw5VsC2q7KkEg96g2Vt1zn5Xiws4O7e9BDlLxcLqWO0WbSDcqnhyfOUDKaOoZAHk6fknWAA==';
const _iosLicense = 'QSVL1.bGljZW5zZWU9QUxQUiBEZW1vIChpT1MpCnByb2R1Y3Q9bHByCnBsYXRmb3JtPWlvcwphcHA9YWkucWF6c21hcnR2aXNpb24uYWxwci5kZW1vLmlvcwpleHBpcmVzPTIwMjctMTItMzEK.z0E4hGnNqxnwi3Q48KrZrHJyvvZJUIsDVyFOmQDuP12gWl0eGEhqRM3xJ4HG9E2Tsn9t6wuZstC1w8SrjiCRDw==';

/// The licence for this platform.
String demoLicense() => Platform.isIOS ? _iosLicense : _androidLicense;
