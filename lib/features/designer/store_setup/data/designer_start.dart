import '../../../../app/di/services.dart';
import '../../../../app/router/app_routes.dart';
import 'store_setup_draft_store.dart';

/// Where a signed-in designer starts: store setup while their store is not
/// set up (first time, or a publish that failed), else the dashboard.
///
/// When the server cannot be asked, an unpublished setup saved on this
/// phone still means "not set up", so the designer is never dropped on an
/// empty dashboard with a failing profile.
Future<String> designerStartRoute() async {
  try {
    return await Services.instance.storeSetup.needsSetup()
        ? AppRoutes.storeBasicInfo
        : AppRoutes.designerHome;
  } catch (_) {
    await StoreSetupDraftStore.restore();
    return StoreSetupDraftStore.hasDraft
        ? AppRoutes.storeBasicInfo
        : AppRoutes.designerHome;
  }
}
