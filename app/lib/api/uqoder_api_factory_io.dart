import 'uqoder_api.dart';
import 'uqoder_api_frb.dart';
import 'uqoder_api_mock.dart';

Future<UqoderApi> createUqoderApi() {
  if (const bool.fromEnvironment('USE_MOCK')) {
    return Future<UqoderApi>.value(MockUqoderApi.normal());
  }
  return UqoderFrbApi.create();
}
