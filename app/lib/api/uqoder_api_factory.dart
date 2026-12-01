import 'uqoder_api.dart';
import 'uqoder_api_factory_io.dart'
    if (dart.library.js_interop) 'uqoder_api_factory_web.dart'
    as platform;

Future<UqoderApi> createUqoderApi() => platform.createUqoderApi();
