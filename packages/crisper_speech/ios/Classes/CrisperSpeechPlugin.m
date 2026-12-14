// SPDX-License-Identifier: MIT
#import "CrisperSpeechPlugin.h"

#include "crisper_speech.h"

// Hands Dart the addresses of the C functions. Looking them up by name would
// fail: this code is linked into the app, whose symbols are stripped.
@implementation CrisperSpeechPlugin
+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar>*)registrar {
  FlutterMethodChannel* channel =
      [FlutterMethodChannel methodChannelWithName:@"crisper_speech"
                                  binaryMessenger:[registrar messenger]];
  [registrar addMethodCallDelegate:[CrisperSpeechPlugin new] channel:channel];
}

- (void)handleMethodCall:(FlutterMethodCall*)call
                  result:(FlutterResult)result {
  if ([call.method isEqualToString:@"functions"]) {
    result(@[
      @((int64_t)(intptr_t)&crisper_speech_transcribe),
      @((int64_t)(intptr_t)&crisper_speech_free),
      @((int64_t)(intptr_t)&crisper_embed)
    ]);
  } else if ([call.method isEqualToString:@"excludeFromBackup"]) {
    NSURL* url = [NSURL fileURLWithPath:call.arguments];
    result(@([url setResourceValue:@YES
                            forKey:NSURLIsExcludedFromBackupKey
                             error:nil]));
  } else {
    result(FlutterMethodNotImplemented);
  }
}
@end
