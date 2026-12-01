import 'uqoder_api.dart';
import 'uqoder_api_mock.dart';

Future<UqoderApi> createUqoderApi() async => MockUqoderApi.normal();
