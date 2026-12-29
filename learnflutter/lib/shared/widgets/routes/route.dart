import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:learnflutter/features/auth/screens/login_screen.dart';
import 'package:learnflutter/features/flutter_3d/pages/flutter_3d_screen.dart';
import 'package:learnflutter/features/scene_3d_test/screens/scene_3d_test_screen.dart';
import 'package:learnflutter/features/house_viewer/screens/house_viewer_screen.dart';
import 'package:learnflutter/features/json_rpc/screens/json_rpc_screen.dart';
import 'package:learnflutter/features/match_entry/screens/match_entry_screen.dart';
import 'package:learnflutter/features/nfc_scan/nfc_scan_screen.dart';
import 'package:learnflutter/features/loading/hud_screen.dart';
import 'package:learnflutter/features/loading/loading_effects_screen.dart';
import 'package:learnflutter/features/loading/shimmer_demo_screen.dart';
import 'package:learnflutter/features/router_demo/router_demo_screen.dart';
import 'package:learnflutter/features/login/screens/login_page.dart';
import 'package:learnflutter/features/component_demos/transformer_page_test_screen.dart';
import 'package:learnflutter/features/component_demos/draggable_example_screen.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/base_loading.dart';
import 'package:learnflutter/features/component_demos/tree_view_test_screen.dart';
import 'package:learnflutter/core/storage/hive_demo/screen/info_screen.dart';
import 'package:learnflutter/main_isolate.dart';
import 'package:learnflutter/core/animation/animation_screen.dart';
import 'package:learnflutter/features/balance_bar_screen/balance_bar_screen.dart';
import 'package:learnflutter/features/camera_wesome/camera_wesome_screen.dart';
import 'package:learnflutter/features/chart/chart_screen.dart';
import 'package:learnflutter/features/chart/pages/sf_cartesian_chart_page.dart';
import 'package:learnflutter/features/chart/pages/sf_circular_chart_page.dart';
import 'package:learnflutter/features/chart/pages/sf_pyramid_chart_page.dart';
import 'package:learnflutter/features/chart/pages/sf_spark_bar_chart_page.dart';
import 'package:learnflutter/features/chat/chat_screen.dart';
import 'package:learnflutter/features/color_picker/color_picker_screen.dart';
import 'package:learnflutter/features/custom_paint/custom_paint_screen.dart';
import 'package:learnflutter/features/custom_scroll/custom_scroll_screen.dart';
import 'package:learnflutter/features/drag_target/drag_target_screen.dart';
import 'package:learnflutter/features/tile_puzzle/tile_puzzle_screen.dart';
import 'package:learnflutter/features/cinema_booking/cinema_booking_screen.dart';
import 'package:learnflutter/features/drop_refresh_control/drop_refresh_screen.dart';
import 'package:learnflutter/features/excel/excel_screen.dart';
import 'package:learnflutter/features/files/file_browser_screen.dart';
import 'package:learnflutter/features/files/path_provider_screen.dart';
import 'package:learnflutter/features/files/pick_file_screen.dart';
import 'package:learnflutter/features/graphics/graphics_screen.dart';
import 'package:learnflutter/features/indicator/indicator_demo_page.dart';
import 'package:learnflutter/features/indicator/indicator_example_screen.dart';
import 'package:learnflutter/features/indicator/indicator_kind.dart';
import 'package:learnflutter/features/log/log_screen.dart';
import 'package:learnflutter/features/log/talker_example_screen.dart';
import 'package:learnflutter/core/services/talker/app_talker.dart';
// import 'package:learnflutter/features/login/page/login_screen.dart';
import 'package:learnflutter/features/map/map_screen.dart';
import 'package:learnflutter/features/map/example/example_map_screen.dart';
import 'package:learnflutter/features/map/offline/offline_mbtiles_map_screen.dart';
import 'package:learnflutter/features/map/google_map_base/google_map_base_screen.dart';
import 'package:learnflutter/features/map/google_map_custom_markers/google_map_custom_markers.dart';
import 'package:learnflutter/features/map/google_map_offline/google_map_offline_screen.dart';
import 'package:learnflutter/features/map/flutter_map_osm/flutter_map_osm_screen.dart';
import 'package:learnflutter/features/material/component/material_badge.dart';
import 'package:learnflutter/features/material/component/material_bottom_app_bar.dart';
import 'package:learnflutter/features/material/component/material_bottom_sheet.dart';
import 'package:learnflutter/features/material/component/material_button_detail.dart';
import 'package:learnflutter/features/material/component/material_checkbox/material_checkbox_detail.dart';
import 'package:learnflutter/features/material/component/material_chip_screen.dart';
import 'package:learnflutter/features/material/component/material_floating_button.dart';
import 'package:learnflutter/features/material/component/material_icon_button_screen.dart';
import 'package:learnflutter/features/material/component/material_lists/example/fade_search_header_example.dart';
import 'package:learnflutter/features/material/component/material_lists/example/header_animation_page.dart';
import 'package:learnflutter/features/material/component/material_lists/example/masonry_sliver_grid_page.dart';
import 'package:learnflutter/features/material/component/material_lists/example/scroll_spy_sliver_view_example.dart';
import 'package:learnflutter/features/material/component/material_lists/example/sliver_animation_list_wrapper_example.dart';
import 'package:learnflutter/features/material/component/material_lists/example/sliver_collapse_FAB_example.dart';
import 'package:learnflutter/features/material/component/material_lists/example/sliver_effects_page.dart';
import 'package:learnflutter/features/material/component/material_lists/example/sliver_empty_state.dart';
import 'package:learnflutter/features/material/component/material_lists/example/sliver_map_preview_example.dart';
import 'package:learnflutter/features/material/component/material_lists/example/sliver_onboarding_with_content_example.dart';
import 'package:learnflutter/features/material/component/material_lists/example/sliver_parallax_sticky_page.dart';
import 'package:learnflutter/features/material/component/material_lists/example/sliver_pull_torefresh_page.dart';
import 'package:learnflutter/features/material/component/material_lists/example/sliver_timeline_page.dart';
import 'package:learnflutter/features/material/component/material_lists/example/sticky_header_example.dart';
import 'package:learnflutter/features/material/component/material_lists/widgets/sliver_appbar_collapsing_header_hero.dart';
import 'package:learnflutter/features/material/component/material_lists/widgets/sliver_appbar_persistent_header_tabbar.dart';
import 'package:learnflutter/features/material/component/material_lists_screen.dart';
import 'package:learnflutter/features/material/component/material_menus_detail.dart';
import 'package:learnflutter/features/material/component/material_navigation_drawer_screen.dart';
import 'package:learnflutter/features/material/component/material_navigation_rail_screen.dart';
import 'package:learnflutter/features/material/component/material_progress_indicators.dart';
import 'package:learnflutter/features/material/component/material_searchbar.dart';
import 'package:learnflutter/features/material/component/material_side_sheet_screen.dart';
import 'package:learnflutter/features/material/component/material_switch.dart';
import 'package:learnflutter/features/material/component/metarial_card/material_card_detail.dart';
import 'package:learnflutter/features/material/component/material_date_picker.dart';
import 'package:learnflutter/features/material/component/material_slider.dart';
import 'package:learnflutter/features/material/component/metarial_carousel/metarial_carousel_detail.dart';
import 'package:learnflutter/features/material/component/metarial_dialog.dart';
import 'package:learnflutter/features/material/component/metarial_divider.dart';
import 'package:learnflutter/features/material/component/metarial_radio_button_screen.dart';
import 'package:learnflutter/features/material/component/metarial_snackbar_screen.dart';
import 'package:learnflutter/features/material/component/metarial_textfield_screen.dart';
import 'package:learnflutter/features/material/material_screen.dart';
import 'package:learnflutter/features/material/component/material_time_picker.dart';
import 'package:learnflutter/features/material/component/material_segmented/material_segmented_screen.dart';
import 'package:learnflutter/features/material/component/material_segmented/segmented_widget.dart';
import 'package:learnflutter/features/menu/menu_controller.dart';
import 'package:learnflutter/features/nested/nested_scroll_screen.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/page_loading_screen.dart';
import 'package:learnflutter/core/services/camera/camera_screen.dart';
import 'package:learnflutter/core/services/camera/model/camera_mode.dart';
import 'package:learnflutter/features/ar_kit/arkit_screen.dart';
import 'package:learnflutter/features/ar_kit/scanner/scanner_screen.dart';
import 'package:learnflutter/features/photo_3d/photo_3d_screen.dart';
import 'package:learnflutter/features/photo_to_3d/photo_to_3d_screen.dart';
import 'package:learnflutter/shared/widgets/routes/argument_screen_model.dart';
import 'package:learnflutter/features/courasel/courasel_screen.dart';
import 'package:learnflutter/features/component_demos/calendar_screen.dart';
import 'package:learnflutter/features/component_demos/calendar_picker_test_screen.dart';
import 'package:learnflutter/core/services/notification_center/notification_center_test_screen.dart';
import 'package:learnflutter/features/datetime_picker/datetime_picker_screen.dart';
import 'package:learnflutter/features/draggbel_scroll/draggel_scroll_screen.dart';
import 'package:learnflutter/core/animation/hero_animation/hero_animation_screen.dart';
import 'package:learnflutter/features/interractive_view/intertiveview_screen.dart';
import 'package:learnflutter/features/matix/matix_screen.dart';
import 'package:learnflutter/features/noti_scroll/notification_scroll_screen.dart';
import 'package:learnflutter/features/number_formart/number_format_screen.dart';
import 'package:learnflutter/features/popover/popover_scren.dart';
import 'package:learnflutter/core/services/qr_code/qr_code_screen.dart';
import 'package:learnflutter/core/services/qr_code/qr_overlays_demo_screen.dart';
import 'package:learnflutter/features/component_demos/tap_builder_test_screen.dart';
import 'package:learnflutter/features/component_demos/keyboard_textfield_example_screen.dart';
import 'package:learnflutter/core/engines/engine_rendering/demo/engine_rendering_example_screen.dart';
import 'package:learnflutter/core/engines/engine_viewport_transform/demo/engine_viewport_transform_example_screen.dart';
import 'package:learnflutter/features/component_demos/luxury_card_stack_test_screen.dart';
import 'package:learnflutter/features/component_demos/swipe_decision_screen.dart';
import 'package:learnflutter/features/reducer/reducer_screen.dart';
import 'package:learnflutter/features/regex/regex_example_screen.dart';
import 'package:learnflutter/features/scan/scan_screen.dart';
import 'package:learnflutter/features/scroll_physic/scroll_effect.dart';
import 'package:learnflutter/features/scroll_physic/scroll_effect_page.dart';
import 'package:learnflutter/features/scroll_physic/scroll_physic_screen.dart';
import 'package:learnflutter/features/setting/setting_screen.dart';
import 'package:learnflutter/features/component_demos/snack_bar_screen.dart';
import 'package:learnflutter/features/slider_vertical/slider_vertical_screen.dart';
import 'package:learnflutter/features/smart_loadmore_screen/smart_loadmore_screen.dart';
import 'package:learnflutter/features/smart_refresh/smart_refresh_screen.dart';
import 'package:learnflutter/features/component_demos/sliver_app_menu_screen.dart';
import 'package:learnflutter/features/test_screen/test_screen.dart';
import 'package:learnflutter/features/theme/page_theme_screen.dart';
import 'package:learnflutter/features/theme/setting_texttheme_screen.dart';
import 'package:learnflutter/features/trouble_shooting/trouble_shooting_screen.dart';
import 'package:learnflutter/features/visibility_detector_demo/visibility_detector_example.dart';
import 'package:learnflutter/features/web_view/web_view_screen.dart';
import 'package:learnflutter/features/web_view/street_view_screen.dart';
import 'package:learnflutter/shared/widgets/navigation/story_router/story_page_container_builder.dart';
import 'package:learnflutter/shared/widgets/navigation/story_router/story_route.dart';
import 'package:learnflutter/features/games/tic_tac_toe/screens/game_screen.dart';
import 'package:learnflutter/features/games/rubik/screens/rubik_screen.dart';
import 'package:learnflutter/features/games/turbo_lane/turbo_lane_screen.dart';
import 'package:learnflutter/features/news/presentation/news_screen.dart';
import 'package:learnflutter/features/onboarding/screens/splash_v1_screen.dart';
import 'package:learnflutter/features/onboarding/screens/onboarding_step1_screen.dart';
import 'package:learnflutter/features/onboarding/screens/onboarding_step2_screen.dart';
import 'package:learnflutter/features/onboarding/screens/onboarding_step3_screen.dart';
import 'package:learnflutter/features/onboarding/screens/onboarding_page_view.dart';
import 'package:learnflutter/features/auth/screens/login_v1_screen.dart';
import 'package:learnflutter/features/auth/screens/register_v1_screen.dart';
import 'package:learnflutter/features/auth/screens/forgot_password_v1_screen.dart';
import 'package:learnflutter/features/home/screens/home_v1_screen.dart';
import 'package:learnflutter/features/setting/screens/settings_v1_screen.dart';
import 'package:learnflutter/features/home/screens/add_habit_v1_screen.dart';
import 'package:learnflutter/features/course/screens/courses_v1_screen.dart';
import 'package:learnflutter/features/community/screens/community_v1_screen.dart';
import 'package:learnflutter/features/course/screens/course_details_v1_screen.dart';
import 'package:learnflutter/features/home/screens/habit_details_v1_screen.dart';
import 'package:learnflutter/features/notification/screens/notifications_v1_screen.dart';
import 'package:learnflutter/features/test_screen/sliver_animation_demo_screen.dart';
import 'package:learnflutter/features/test_screen/fps_guaranteed_demo_screen.dart';
import 'package:learnflutter/features/test_screen/tiktok_animation_demo_screen.dart';
import 'package:learnflutter/core/animation/core_anim/core_anim_playground_screen.dart';
import 'package:learnflutter/core/engines/engine_particle/demo/particle_demo_screen.dart';
import 'package:learnflutter/core/network/network_demo_screen.dart';
import 'package:learnflutter/features/test_screen/pagination_demo_screen.dart';
import 'package:learnflutter/features/test_screen/engine_dialog_demo_screen.dart';
import 'package:learnflutter/features/test_screen/app_stepper_demo_screen.dart';
import 'package:learnflutter/features/test_screen/google_map_engine_demo_screen.dart';
import 'package:learnflutter/features/test_screen/queue_engine_demo_screen.dart';
import 'package:learnflutter/features/test_screen/network_queue_demo_screen.dart';
import 'package:learnflutter/features/test_screen/live_activity_demo_screen.dart';
import 'package:learnflutter/features/share_extension/screens/share_extension_screen.dart';
import 'package:learnflutter/features/test_screen/local_notification_demo_screen.dart';
import 'package:learnflutter/features/test_screen/widgets_gallery_demo_screen.dart';
import 'package:learnflutter/features/camera_opencv/camera_depth_screen.dart';
import 'package:learnflutter/features/camera_opencv/depth_gallery_screen.dart';
import 'package:learnflutter/features/camera_opencv/photo_measure_screen.dart';
import 'package:learnflutter/features/camera_opencv/camera_object_detect_screen.dart';
import 'package:learnflutter/features/camera_opencv/camera_opencv_screen.dart';
import 'package:learnflutter/features/dartcv/dartcv_demo_screen.dart';
import 'package:learnflutter/features/rubik_solver/screens/rubik_solver_screen.dart';
import 'package:learnflutter/features/language_switch/language_switch_screen.dart';
// import 'package:path/path.dart';

class Routes {
  Routes._();

  static late String? currentRoot;

  static const String defaultRoute = "/";
  static const String routerDemo = "/router";
  static const String testScreen = "/test_screen";
  static const String courasel = "/courasel_screen";
  static const String nesredScroll = "/nested_scroll_screen";
  static const String basic = "/basic";
  static const String nocenter = "/nocenter";
  static const String image = "/image";
  static const String complicated = "/complicated";
  static const String enlarge = "/enlarge";
  static const String manual = "/manual";
  static const String noloop = "/noloop";
  static const String vertical = "/vertical";
  static const String fullscreen = "/fullscreen";
  static const String printQRCode = "/print_qr_code";
  static const String ondemand = "/ondemand";
  static const String indicator = "/indicator";
  static const String prefetch = "/prefetch";
  static const String reason = "/reason";
  static const String position = "/position";
  static const String multiple = "/multiple";
  static const String zoom = "/zoom";
  static const String menuControler = "/MenuController";
  static const String bmprogresshudScreen = "/bmprogresshud_screen";
  static const String intertiveviewScreen = "/intertiveview_screen";
  static const String popoverScreen = "/popover_scren";
  static const String datetimePickerScreen = "/datetime_picker_screen";
  static const String datePicker = "/date_picker";
  static const String dateTimeInput = "/date_time_input";
  static const String calender = "/calender";
  static const String calendarPickerTest = "/calendar_picker_test";
  static const String notificationCenterTest = "/notification_center_test";
  static const String tiePickerScreen = "/tie_picker_screen";
  static const String progressHudScreen = "/progress_hud_screen";
  static const String shimmerWidget = "/shimmer_widget";
  static const String shimmerBaseTest = "/shimmer_base_test";
  static const String matixScreen = "/matix_screen";
  static const String heroAnimationScreen = "/hero_animation_screen";
  static const String infoScreen = "/info_screen";
  static const String snackBarScreen = "/snack_bar_screen";
  static const String pageLoadingScreen = "/page_loading_screen";
  static const String cameraScreen = "/camera_screen";
  static const String rubikSolver = 'rubik_solver';
  static const String openFileScreen = "/open_file_screen";
  static const String pathProviderScreen = "/path_provider_screen";
  static const String webBrowserScreen = "/web_browser_screen";
  static const String draggelScrollScreen = "/draggel_scroll_screen";
  static const String pageThemeScreen = "/page_theme_screen";
  static const String numberFormatScreen = "/number_format_screen";
  static const String silderVerticalScreen = 'slider_vertical_screen';
  static const String materialSegmentedScreen = 'material_segmented_screen';
  static const String animationScreen = 'animation_screen';
  static const String setting = 'setting_screen';
  static const String arkit = 'arkit_screen';
  static const String lidarScanner = 'lidar_scanner_screen';
  static const String photo3D = 'photo_3d_screen';
  static const String photoTo3D = 'photo_to_3d_screen';
  static const String colorPicker = 'color_picker_screen';
  static const String refreshControl = 'smart_refresh_screen';
  static const String chart = 'chart_screen';
  static const String dragTargetScreen = 'drag_target_screen';
  static const String tilePuzzleScreen = 'tile_puzzle_screen';
  static const String cinemaBookingScreen = 'cinema_booking_screen';
  static const String regexExampleScreen = 'regex_example_screen';
  static const String customScrollScreen = 'custom_scroll_screen';
  static const String materialScreen = 'material_screen';
  static const String materialBadge = 'material_badge';
  static const String materialBottomAppbar = 'material_bottom_app_bar';
  static const String materialBottomSheet = 'material_bottom_sheet';
  static const String materialButton = 'material_button_detail';
  static const String materialCard = 'material_card_detail';
  static const String materialCarousel = 'metarial_carousel_detail';
  static const String materialDatePicker = 'material_date_picker';
  static const String materialTimePicker = 'material_time_picker';
  static const String materialSlider = 'material_slider';
  static const String materialCheckbox = 'material_checkbox_detail';
  static const String materialDialog = 'metarial_dialog';
  static const String materialDivider = 'metarial_divider';
  static const String materialFloatingButton = 'material_floating_button';
  static const String materialProgressIndicators = "material_progress_indicators";
  static const String materialTextField = "metarial_textfield_screen";
  static const String materialSwitch = "material_switch";
  static const String materialNavigationDrawer = 'material_navigation_drawer_screen';
  static const String materialSearchBar = 'material_searchbar';
  static const String materialChip = 'material_chip_screen';
  static const String materialRadioButton = 'metarial_radio_button_screen';
  static const String materialMenu = 'material_menus_detail';
  static const String materialSnackbar = 'metarial_snackbar_screen';
  static const String materialNavigationRail = "material_navigation_rail_screen";
  static const String materialSideSheetScreen = "material_side_sheet_screen";
  static const String materialIConButton = "material_icon_button_screen";
  static const String materialLists = "material_lists_screen";
  static const String graphicsScreen = 'graphics_screen';
  static const String customPaintScreen = "custom_paint_screen";
  static const String reducerScreen = "reducer_screen";
  static const String notificationScrollScreen = "notification_scroll_screen";
  static const String menu = "menu";
  static const String log = "log";
  static const String pickFile = "pick_file_screen";
  static const String matchEntry = "match_entry_screen";
  static const String scanScreen = 'scan_screen';
  static const String nfcScan = 'nfc_scan_screen';
  static const String segmented = 'segmented_widget';
  static const String balanceBar = 'balanece_bar';
  static const String treeScreen = 'tree_view_screen';
  static const String draggableExampleScreen = 'draggable_example_screen';
  static const String troubleShootingScreen = 'trouble_shooting_screen';
  static const String chatScreen = 'chat_screen';
  static const String dropRefresh = 'drop_refresh_screen';
  static const String mapScreen = 'map_screen';
  static const String exampleMapScreen = 'example_map_screen';
  static const String offlineMbtilesMapScreen = 'offline_mbtiles_map_screen';
  static const String isolateParseScreen = 'isolate_parse_screen';
  static const String smartLoadmoreScreen = "smart_loadmore_screen";
  static const String webViewScreen = "web_view_screen";
  static const String streetViewScreen = "street_view_screen";
  static const String qrScreen = 'qr_code_screen';
  static const String qrOverlaysDemoScreen = 'qr_overlays_demo_screen';
  static const String tapBuilderDemoScreen = 'tap_builder_demo_screen';
  static const String keyboardTextFieldDemoScreen = '/keyboard_textfield_demo';
  static const String engineRenderingDemoScreen = '/engine_rendering_demo';
  static const String engineViewportTransformDemoScreen = '/engine_viewport_transform_demo';
  static const String luxuryCardStackDemoScreen = 'luxury_card_stack_demo_screen';
  static const String swipeDecision = 'swipe_decision';
  static const String excellScreen = 'excel_screen';
  static const String login = "login_screen";
  static const String transformerPageView = "transformer_page_view";
  static const String googleMapBase = 'google_map_base';
  static const String googleMapCustomMarkers = 'google_map_custom_markers';
  static const String newLogin = "/new_login";
  static const String newsScreen = "/news_screen";
  static const String googleMapOffline = "/google_map_offline";
  static const String sliverAnimationDemo = "/sliver_animation_demo";
  static const String fpsGuaranteedDemo = "/fps_guaranteed_demo";
  static const String tiktokAnimationDemo = "/tiktok_animation_demo";
  static const String coreAnimPlayground = "/core_anim_playground";
  static const String particleEngineDemo = "/particle_engine_demo";
  static const String networkDemo = "/network_demo";
  static const String paginationDemo = "/pagination_demo";
  static const String engineDialogDemo = "/engine_dialog_demo";
  static const String appStepperDemo = "/app_stepper_demo";
  static const String googleMapEngineDemo = "/google_map_engine_demo";
  static const String queueEngineDemo = "/queue_engine_demo";
  static const String networkQueueDemo = "/network_queue_demo";
  static const String localNotificationDemo = "/local_notification_demo";
  static const String liveActivityDemo = "/live_activity_demo";
  static const String shareExtension = "/share_extension";
  static const String widgetsGalleryDemo = "/widgets_gallery_demo";
  static const String shimmerDemo = "/shimmer_demo";
  static const String languageSwitchDemo = '/language_switch_demo';

  // Monumental Habits Onboarding
  static const String splashV1 = "/splash_v1";
  static const String onboardingStep1 = "/onboarding_step1";
  static const String onboardingStep2 = "/onboarding_step2";
  static const String onboardingStep3 = "/onboarding_step3";
  static const String onboardingPageView = "/onboarding_page_view";
  static const String loginV1 = "/login_v1";
  static const String registerV1 = "/register_v1";
  static const String forgotPasswordV1 = "/forgot_password_v1";
  static const String homeV1 = "/home_v1";
  static const String settingsV1 = "/settings_v1";
  static const String addHabitV1 = "/add_habit_v1";
  static const String coursesV1 = "/courses_v1";
  static const String communityV1 = "/community_v1";
  static const String courseDetailsV1 = "/course_details_v1";
  static const String habitDetailsV1 = "/habit_details_v1";
  static const String notificationsV1 = "/notifications_v1";

  // flutter_map OSM
  static const String flutterMapOsmScreen = 'flutter_map_osm_screen';

  //*regions Sliver
  static const String sliverAppbarCollapsingHeaderHero = "sliver_appbar_collapsing_header_hero";
  static const String sliverAppbarPersistentHeaderTabbar = "sliver_appbar_persistent_header_tabbar";
  static const String sliverAnimationListWrapperExample = "sliver_animation_list_wrapper_example";
  static const String sliverParalaxSticky = "sliver_parallax_sticky_page";
  static const String sliverMasonryGrid = "masonry_sliver_grid_page";
  static const String sliverEmptyState = "sliver_empty_state";
  static const String sliverHeaderAnimationPage = "header_animation_page";
  static const String sliverEffects = "sliver_effects_page";
  static const String sliverCollapseToFAB = "sliver_collapse_FAB_example";
  static const String sliverPullToRefreshPage = "sliver_pull_torefresh_page";
  static const String sliverTimeLinePage = "sliver_timeline_page";
  static const String scrollSpySliverViewExample = "scroll_spy_sliver_view_example";
  static const String stickyHeaderExample = "sticky_header_example";
  static const String sliverOnboardingWithContentExample = "sliver_onboarding_with_content_example";
  static const String sliverMapPreviewExample = "sliver_map_preview_example";
  static const String sliverFadeSearchHeaderExample = "fade_search_header_example";
  //*regions Sliver

  static const String visibilityDetectorExample = "visibility_detector_example";
  static const String flutter3dScreen = "flutter_3d_screen";
  static const String scene3dTestScreen = "scene_3d_test_screen";
  static const String houseViewerScreen = "house_viewer_screen";
  static const String jsonRpcScreen = "json_rpc_screen";

  //*regions Chart
  static const String sfCartesianChartPage = "sf_cartesian_chart_page";
  static const String sfSparkBarChartPage = "sf_spark_bar_chart_page";
  static const String sfCircularChartPage = "sf_circular_chart_page";
  static const String sfPyramidChartPage = "sf_pyramid_chart_page";

  //*regions Chart

  //*regions Indicator
  static const String indicatorExampleScreen = "indicator_example_screen";

  static const String dropWaterIndicator = "drop_water_indicator";
  static const String iceCreamIndicator = "ice_cream_indicator";
  static const String fetchMoreIndicator = "fetch_more_indicator_page";
  static const String dropWaterLottieRefreshIndicator = "drop_water_lottie_refresh_indicator_page";
  static const String arrowDownIndicator = "arrow_down_indicator_page";
  static const String homeRefreshIndicator = "home_refresh_indicator_page";

  //*regions Indicator

  //* regions ScrollPhysic
  static const String scrollPhysicScreen = "scroll_physic_screen";
  static const String alwaysBounceScrollPhysicsExample = "always_bounce_scroll_physics_example";
  static const String noScrollPhysicExample = "no_scroll_physics_example";
  static const String noBounceScrollPhysicsExample = "no_bounce_scroll_physics_example";
  static const String reversedScrollPhysicsExample = "reversed_scroll_physics_example";
  static const String rubberBandScrollPhysicsExample = "rubber_band_scroll_physics_example";
  static const String slowDownScrollPhysicsExample = "slow_down_scroll_physics_example";
  static const String snappingScrollPhysicsExample = "snapping_scroll_physics_example";
  static const String rubberSpringBackPhysicsExample = "rubber_spring_back_physics_example";
  //* regions ScrollPhysic
  static const String pmsSDKLogin = "pms_login";

  // mobimap_module
  static const String mobimapModule = "mobimap_module_app";

  static const String camerawesome = "camera_wesome_screen";

  // flutter text theme
  static const String settingTextThemeScreen = "setting_text_theme_screen";

  // game tic tac toe
  static const String ticTacToeGame = 'tic_tac_toe_game';

  // game rubik
  static const String rubikGame = 'rubik_game';
  static const String turboLaneGame = 'turbo_lane_game';

  // talker logger example
  static const String talkerScreen = 'talker_example_screen';
  static const String dartcvDemo = '/dartcv_demo';
  static const String cameraOpencv = '/camera_opencv';
  static const String cameraObjectDetect = '/camera_object_detect';
  static const String cameraDepth = '/camera_depth';
  static const String depthGallery = '/depth_gallery';
  static const String photoMeasure = '/photo_measure';

  static String current(BuildContext context) => ModalRoute.of(context)?.settings.name ?? '';

  static Route<dynamic>? generateRoute(RouteSettings settings) {
    // learnflutter://open/router/product/3 — Android đưa nguyên URI, iOS chỉ đưa phần path.
    final path = Uri.tryParse(settings.name ?? '')?.path ?? '';
    if (path == routerDemo || path.startsWith('$routerDemo/')) {
      final location = path.substring(routerDemo.length);
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => RouterDemoScreen(initialLocation: location.isEmpty ? '/' : location),
      );
    }
    final arguments = settings.arguments != null && settings.arguments is ArgumentsScreenModel ? settings.arguments as ArgumentsScreenModel : ArgumentsScreenModel(title: "unknowns");
    switch (settings.name) {
      case talkerScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: talkerScreen),
          builder: (_) => TalkerExampleScreen(talker: AppTalker.instance),
        );
      case rubikGame:
        return MaterialPageRoute(
          settings: RouteSettings(name: rubikGame),
          builder: (_) => const RubikScreen(),
        );
      case turboLaneGame:
        return MaterialPageRoute(
          settings: RouteSettings(name: turboLaneGame),
          builder: (_) => const TurboLaneScreen(),
        );
      case ticTacToeGame:
        return MaterialPageRoute(
          settings: RouteSettings(name: ticTacToeGame),
          builder: (_) => const GameScreen(),
        );
      case sliverAnimationDemo:
        return MaterialPageRoute(
          settings: RouteSettings(name: sliverAnimationDemo),
          builder: (_) => const SliverAnimationDemoScreen(),
        );
      case fpsGuaranteedDemo:
        return MaterialPageRoute(
          settings: RouteSettings(name: fpsGuaranteedDemo),
          builder: (_) => const FPSGuaranteedDemoScreen(),
        );
      case tiktokAnimationDemo:
        return MaterialPageRoute(
          settings: RouteSettings(name: tiktokAnimationDemo),
          builder: (_) => const TikTokAnimationDemoScreen(),
        );
      case coreAnimPlayground:
        return MaterialPageRoute(
          settings: RouteSettings(name: coreAnimPlayground),
          builder: (_) => const CoreAnimPlaygroundScreen(),
        );
      case particleEngineDemo:
        return MaterialPageRoute(
          settings: RouteSettings(name: particleEngineDemo),
          builder: (_) => const ParticleDemoScreen(),
        );
      case networkDemo:
        return MaterialPageRoute(
          settings: RouteSettings(name: networkDemo),
          builder: (_) => const NetworkDemoScreen(),
        );
      case paginationDemo:
        return MaterialPageRoute(
          settings: RouteSettings(name: paginationDemo),
          builder: (_) => const PaginationDemoScreen(),
        );
      case engineDialogDemo:
        return MaterialPageRoute(
          settings: RouteSettings(name: engineDialogDemo),
          builder: (_) => const EngineDialogDemoScreen(),
        );
      case appStepperDemo:
        return MaterialPageRoute(
          settings: const RouteSettings(name: appStepperDemo),
          builder: (_) => const AppStepperDemoScreen(),
        );
      case googleMapEngineDemo:
        return MaterialPageRoute(
          settings: const RouteSettings(name: googleMapEngineDemo),
          builder: (_) => const GoogleMapEngineDemoScreen(),
        );
      case queueEngineDemo:
        return MaterialPageRoute(
          settings: const RouteSettings(name: queueEngineDemo),
          builder: (_) => const QueueEngineDemoScreen(),
        );
      case networkQueueDemo:
        return MaterialPageRoute(
          settings: const RouteSettings(name: networkQueueDemo),
          builder: (_) => const NetworkQueueDemoScreen(),
        );
      case localNotificationDemo:
        return MaterialPageRoute(
          settings: const RouteSettings(name: localNotificationDemo),
          builder: (_) => const LocalNotificationDemoScreen(),
        );
      case liveActivityDemo:
        return MaterialPageRoute(
          settings: const RouteSettings(name: liveActivityDemo),
          builder: (_) => const LiveActivityDemoScreen(),
        );
      case shareExtension:
        return MaterialPageRoute(
          settings: const RouteSettings(name: shareExtension),
          builder: (_) => const ShareExtensionScreen(),
        );
      case widgetsGalleryDemo:
        return MaterialPageRoute(
          settings: const RouteSettings(name: widgetsGalleryDemo),
          builder: (_) => const WidgetsGalleryDemoScreen(),
        );
      case shimmerDemo:
        return MaterialPageRoute(
          settings: const RouteSettings(name: shimmerDemo),
          builder: (_) => const ShimmerDemoScreen(),
        );
      case languageSwitchDemo:
        return MaterialPageRoute(
          settings: const RouteSettings(name: languageSwitchDemo),
          builder: (_) => const LanguageSwitchDemoScreen(),
        );
      case dartcvDemo:
        return MaterialPageRoute(
          settings: const RouteSettings(name: dartcvDemo),
          builder: (_) => const DartCVDemoScreen(),
        );
      case rubikSolver:
        return MaterialPageRoute(
          settings: RouteSettings(name: rubikSolver),
          builder: (_) => const RubikSolverScreen(),
        );
      case cameraOpencv:
        return MaterialPageRoute(
          settings: const RouteSettings(name: cameraOpencv),
          builder: (_) => const CameraOpenCVScreen(),
        );
      case cameraObjectDetect:
        return MaterialPageRoute(
          settings: const RouteSettings(name: cameraObjectDetect),
          builder: (_) => const CameraObjectDetectScreen(),
        );
      case cameraDepth:
        return MaterialPageRoute(
          settings: const RouteSettings(name: cameraDepth),
          builder: (_) => const CameraDepthScreen(),
        );
      case depthGallery:
        return MaterialPageRoute(
          settings: const RouteSettings(name: depthGallery),
          builder: (_) => const DepthGalleryScreen(),
        );
      case photoMeasure:
        return MaterialPageRoute(
          settings: const RouteSettings(name: photoMeasure),
          builder: (_) => const PhotoMeasureScreen(),
        );
      case testScreen:
        return MaterialPageRoute(
          settings: RouteSettings(name: testScreen),
          builder: (_) => TestScreen(),
        );
      case splashV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: splashV1),
          builder: (_) => const SplashV1Screen(),
        );
      case onboardingStep1:
        return MaterialPageRoute(
          settings: RouteSettings(name: onboardingStep1),
          builder: (_) => OnboardingStep1Screen(onNext: () {}, onSkip: () {}),
        );
      case onboardingStep2:
        return MaterialPageRoute(
          settings: RouteSettings(name: onboardingStep2),
          builder: (_) => OnboardingStep2Screen(onNext: () {}, onSkip: () {}),
        );
      case onboardingStep3:
        return MaterialPageRoute(
          settings: RouteSettings(name: onboardingStep3),
          builder: (_) => OnboardingStep3Screen(onGetStarted: () {}),
        );
      case onboardingPageView:
        return MaterialPageRoute(
          settings: RouteSettings(name: onboardingPageView),
          builder: (_) => const OnboardingPageView(),
        );
      case loginV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: loginV1),
          builder: (_) => const LoginV1Screen(),
        );
      case registerV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: registerV1),
          builder: (_) => const RegisterV1Screen(),
        );
      case forgotPasswordV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: forgotPasswordV1),
          builder: (_) => const ForgotPasswordV1Screen(),
        );
      case homeV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: homeV1),
          builder: (_) => const HomeV1Screen(),
        );
      case settingsV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: settingsV1),
          builder: (_) => const SettingsV1Screen(),
        );
      case addHabitV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: addHabitV1),
          builder: (_) => const AddHabitV1Screen(),
        );
      case coursesV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: coursesV1),
          builder: (_) => const CoursesV1Screen(),
        );
      case communityV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: communityV1),
          builder: (_) => const CommunityV1Screen(),
        );
      case courseDetailsV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: courseDetailsV1),
          builder: (_) => const CourseDetailsV1Screen(),
        );
      case habitDetailsV1:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          settings: RouteSettings(name: habitDetailsV1),
          builder: (_) => HabitDetailsV1Screen(
            habitName: args?['habitName'] ?? 'Habit',
          ),
        );
      case notificationsV1:
        return MaterialPageRoute(
          settings: RouteSettings(name: notificationsV1),
          builder: (_) => const NotificationsV1Screen(),
        );
      case transformerPageView:
        return MaterialPageRoute(
          settings: RouteSettings(name: transformerPageView),
          builder: (_) => const TransformerPageTestScreen(),
        );
      case courasel:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: courasel),
          builder: (_) => CarouselDemoHome(),
        );
      case nesredScroll:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: nesredScroll),
          builder: (_) => const NestedScrollScreen(),
        );
      case basic:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: basic),
          builder: (_) => BasicDemo(),
        );
      case nocenter:
        return MaterialPageRoute(
          settings: RouteSettings(name: nocenter),
          builder: (_) => NoCenterDemo(),
        );
      case image:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: image),
          builder: (_) => ImageSliderDemo(),
        );
      case complicated:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: complicated),
          builder: (_) => ComplicatedImageDemo(),
        );
      case enlarge:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: enlarge),
          builder: (_) => EnlargeStrategyDemo(),
        );
      // case manual:
      //   return SlideRightRoute(
      //     routeSettings:  RouteSettings(name: manual),
      //     builder: (_) => ManuallyControlledSlider(),
      //   );
      case noloop:
        return MaterialPageRoute(
          settings: RouteSettings(name: noloop),
          builder: (_) => NoonLoopingDemo(),
        );
      case vertical:
        return MaterialPageRoute(
          settings: RouteSettings(name: vertical),
          builder: (_) => VerticalSliderDemo(),
        );
      case fullscreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: fullscreen),
          builder: (_) => FullscreenSliderDemo(),
          vertical: true,
        );
      case ondemand:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: ondemand),
          builder: (_) => OnDemandCarouselDemo(),
        );
      // case indicator:
      //   return SlideRightRoute(
      //     routeSettings:  RouteSettings(name: indicator),
      //     builder: (_) => CarouselWithIndicatorDemo(),
      //   );
      case prefetch:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: prefetch),
          builder: (_) => PrefetchImageDemo(),
        );
      // case reason:
      //   return SlideRightRoute(
      //     routeSettings:  RouteSettings(name: reason),
      //     builder: (_) => CarouselChangeReasonDemo(),
      //   );
      case position:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: position),
          builder: (_) => KeepPageviewPositionDemo(),
        );
      case multiple:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: multiple),
          builder: (_) => MultipleItemDemo(),
        );
      case zoom:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: zoom),
          builder: (_) => EnlargeStrategyZoomDemo(),
        );
      case menuControler:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: menuControler),
          builder: (_) => HomeMenuController(),
        );
      case bmprogresshudScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: bmprogresshudScreen),
          builder: (_) => const HudScreen(),
        );
      case intertiveviewScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: intertiveviewScreen),
          builder: (_) => InteractiveViewerExample(),
        );
      case popoverScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: popoverScreen),
          builder: (_) => PopoverExample(),
        );
      case datetimePickerScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: datetimePickerScreen),
          builder: (_) => DatePickerScreen(),
        );
      case dateTimeInput:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: dateTimeInput),
          builder: (_) => DatePickerScreen(),
        );
      case calender:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: calender),
          builder: (_) => CalenderScreen(
            title: '',
          ),
        );
      case calendarPickerTest:
        return SlideRightRoute(
          routeSettings: const RouteSettings(name: calendarPickerTest),
          builder: (_) => const CalendarPickerTestScreen(),
        );
      case notificationCenterTest:
        return SlideRightRoute(
          routeSettings: const RouteSettings(name: notificationCenterTest),
          builder: (_) => const NotificationCenterTestScreen(),
        );
      case progressHudScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: progressHudScreen),
          builder: (_) => const HudScreen(),
        );
      case shimmerWidget:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: shimmerWidget),
          builder: (_) => const LoadingEffectsScreen(),
        );
      case shimmerBaseTest:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: shimmerBaseTest),
          builder: (_) => const ShimmerDemoScreen(),
        );
      case matixScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: matixScreen),
          builder: (_) => MatrixScreen(),
        );
      case heroAnimationScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: heroAnimationScreen),
          builder: (_) => const HeroGalleryScreen(),
        );
      case infoScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: infoScreen),
          builder: (_) => const InfoScreen(),
        );
      case snackBarScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: snackBarScreen),
          builder: (_) => AweseomSnackBarExample(),
        );
      case pageLoadingScreen:
        return SlideRightRoute(
            routeSettings: RouteSettings(name: pageLoadingScreen),
            builder: (_) => PageLoadingScreen(
                  message: 'Đang cập nhật dữ liệu...',
                ));
      case cameraScreen:
        final cameraArgs = settings.arguments is Map ? (settings.arguments as Map) : null;
        final initialMode = (cameraArgs?['initialMode'] ?? cameraArgs?['mode']) as CameraMode? ?? CameraMode.photo;
        final minZoom = (cameraArgs?['minZoom'] as num?)?.toDouble();
        final maxZoom = (cameraArgs?['maxZoom'] as num?)?.toDouble();
        final maxLength = (cameraArgs?['maxLength'] ?? cameraArgs?['maxleght']) as int?;
        final modesList = cameraArgs?['modes'];
        final modes = modesList is List ? List<CameraMode>.from(modesList) : null;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: cameraScreen),
          builder: (_) => CameraScreen(
            initialMode: initialMode,
            onPhotoCaptured: cameraArgs?['onPhotoCaptured'] as void Function(XFile)?,
            onVideoRecorded: cameraArgs?['onVideoRecorded'] as void Function(XFile)?,
            minZoom: minZoom,
            maxZoom: maxZoom,
            maxLength: maxLength,
            modes: modes,
          ),
        );
      case openFileScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: openFileScreen),
          builder: (_) => const FileBrowserScreen(),
        );
      case pathProviderScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: pathProviderScreen),
          builder: (_) => const PathProviderScreen(),
        );

      // case webBrowserScreen:
      //   return SlideRightRoute(
      //     routeSettings: RouteSettings(name: webBrowserScreen),
      //     builder: (_) => WebViewExample(),
      //   );

      case draggelScrollScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: draggelScrollScreen),
          builder: (_) => DraggbleScrollScreen(),
        );
      case pageThemeScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: pageThemeScreen),
          builder: (_) => TestThemeScreen(),
        );
      case numberFormatScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: numberFormatScreen),
          builder: (_) => NumberFormatterScreen(),
        );
      case silderVerticalScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: silderVerticalScreen),
          builder: (_) => SliderVerticalScreen(),
        );
      case materialSegmentedScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialSegmentedScreen),
          builder: (_) => MaterialSegmentedScreen(),
        );
      case animationScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: animationScreen),
          builder: (_) => TransitionsHomePage(),
        );
      case setting:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: setting),
          builder: (_) => SettingScreen(),
        );
      case arkit:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: arkit),
          builder: (_) => const ARKitScreen(),
        );
      case lidarScanner:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: lidarScanner),
          builder: (_) => const ScannerScreen(),
        );
      case photo3D:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: photo3D),
          builder: (_) => const Photo3DScreen(),
        );
      case photoTo3D:
        final file = settings.arguments as XFile;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: photoTo3D),
          builder: (_) => PhotoTo3DScreen(imageFile: file),
        );
      case colorPicker:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: colorPicker),
          builder: (_) => ColorPickerScreen(),
        );
      case refreshControl:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: refreshControl),
          builder: (_) => SmartRefreshScreen(),
        );
      case chart:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: chart),
          builder: (_) => ChartScreen(),
        );
      case dragTargetScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: dragTargetScreen),
          builder: (_) => DragTargetScreen(),
        );
      case tilePuzzleScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: tilePuzzleScreen),
          builder: (_) => const TilePuzzleScreen(),
        );
      case cinemaBookingScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: cinemaBookingScreen),
          builder: (_) => const CinemaBookingScreen(),
        );
      case regexExampleScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: regexExampleScreen),
          builder: (_) => RegexExampleScreen(),
        );
      case customScrollScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: customScrollScreen),
          builder: (_) => const CustomScrollScreen(),
        );
      case materialScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialScreen),
          builder: (_) => MaterialScreen(),
        );
      case googleMapBase:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: googleMapBase),
          builder: (_) => const GoogleMapBaseScreen(),
        );
      case googleMapCustomMarkers:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: googleMapCustomMarkers),
          builder: (_) => BlocProvider(
            create: (_) => TestMarkersCubit(),
            child: const CustomMarkersTestScreen(),
          ),
        );
      case materialBadge:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          // final data = arguments.da
          routeSettings: RouteSettings(name: materialBadge),
          builder: (_) => MaterialBadge(data: param),
        );
      case materialBottomAppbar:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialBottomAppbar),
          builder: (_) => MaterialBottomAppBar(data: param),
        );
      case materialBottomSheet:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialBottomSheet),
          builder: (_) => MaterialBottomSheet(data: param),
        );
      case materialButton:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialButton),
          builder: (_) => MaterialButtonDetail(data: param),
        );
      case materialCard:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialCard),
          builder: (_) => MaterialCardDetail(data: param),
        );
      case materialCarousel:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialCarousel),
          builder: (_) => MaterialCarouselDetail(data: param),
        );
      case materialCheckbox:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialCheckbox),
          builder: (_) => MaterialCheckBoxDetail(data: param),
        );
      case materialDatePicker:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialDatePicker),
          builder: (_) => MaterialDatePicker(data: param),
        );
      case materialTimePicker:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialTimePicker),
          builder: (_) => (MaterialTimePicker(data: param)),
        );
      case materialSlider:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialSlider),
          builder: (_) => (MaterialSlider(data: param)),
        );
      case materialDialog:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialDialog),
          builder: (_) => (MaterialDialog(data: param)),
        );
      case materialDivider:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialDivider),
          builder: (_) => (MaterialDividerDetail(data: param)),
        );
      case materialFloatingButton:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialFloatingButton),
          builder: (_) => (MaterialFloatingButtonDetail(data: param)),
        );
      case materialProgressIndicators:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialProgressIndicators),
          builder: (_) => (MaterialProgressIndicators(data: param)),
        );
      case materialTextField:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialTextField),
          builder: (_) => (MaterialTextFieldScreen(data: param)),
        );
      case materialSwitch:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialSwitch),
          builder: (_) => (MaterialSwitch(data: param)),
        );
      case materialNavigationDrawer:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialNavigationDrawer),
          builder: (_) => (MaterialNavigationDrawerScreen(data: param)),
        );
      case materialSearchBar:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialSearchBar),
          builder: (_) => (MaterialSearchbar(data: param)),
        );
      case materialChip:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialChip),
          builder: (_) => (MaterialChipScreen(data: param)),
        );

      case materialRadioButton:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialRadioButton),
          builder: (_) => (MaterialRaidoButtonScreen(data: param)),
        );
      case materialMenu:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialMenu),
          builder: (_) => (MaterialMenuDetailScreen(data: param)),
        );
      case materialSnackbar:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialSnackbar),
          builder: (_) => (MaterialSnackbarScreen(data: param)),
        );
      case materialNavigationRail:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialNavigationRail),
          builder: (_) => (MaterialNavigationRailScreen(data: param)),
        );

      case materialSideSheetScreen:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialSideSheetScreen),
          builder: (_) => (MaterialSideSheetScreen(data: param)),
        );
      case materialIConButton:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialIConButton),
          builder: (_) => (MaterialIconButtonScreen(data: param)),
        );
      case materialLists:
        final param = arguments.data as RouterMaterialModel;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: materialLists),
          builder: (_) => (MaterialListsDetail(data: param)),
        );
      case graphicsScreen:
        return SlideRightRoute(routeSettings: RouteSettings(name: graphicsScreen), builder: (_) => GraphicsScreen());
      case customPaintScreen:
        return SlideRightRoute(routeSettings: RouteSettings(name: customPaintScreen), builder: (_) => CustomPainterScreen());
      case reducerScreen:
        return SlideRightRoute(routeSettings: RouteSettings(name: reducerScreen), builder: (_) => ReducerScreen());
      case notificationScrollScreen:
        return SlideRightRoute(routeSettings: RouteSettings(name: notificationScrollScreen), builder: (_) => NotificationScrollScreen());
      case menu:
        return SlideRightRoute(routeSettings: RouteSettings(name: menu), builder: (_) => const SliverAppMenuScreen());
      case log:
        return SlideRightRoute(routeSettings: RouteSettings(name: log), builder: (_) => LogScreen());
      case pickFile:
        return SlideRightRoute(routeSettings: RouteSettings(name: pickFile), builder: (_) => const PickFileScreen());
      case matchEntry:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: matchEntry),
          builder: (_) => const MatchEntryScreen(),
        );
      case nfcScan:
        return SlideRightRoute(routeSettings: RouteSettings(name: nfcScan), builder: (_) => const NfcScanScreen());
      case scanScreen:
        return SlideRightRoute(routeSettings: RouteSettings(name: scanScreen), builder: (_) => ScanScreen());
      case segmented:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: segmented),
          builder: (_) => BaseLoading(
            isLoading: false,
            child: SizedBox(
              height: 44,
              child: SegmentedWidget(
                splitRatio: 0.2,
                color1: Colors.red,
                color2: Colors.blue,
              ),
            ),
          ),
        );
      case balanceBar:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: balanceBar),
          builder: (_) => BalanceBarScreen(),
        );
      case treeScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: treeScreen),
          builder: (_) => const TreeViewTestScreen(),
        );
      case draggableExampleScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: draggableExampleScreen),
          builder: (_) => DraggableExampleScreen(),
        );
      case troubleShootingScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: troubleShootingScreen),
          builder: (_) => TroubleShootingScreen(),
        );
      case chatScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: chatScreen),
          builder: (_) => ChatScreen(),
        );
      case dropRefresh:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: dropRefresh),
          builder: (_) => DropRefreshScreen(),
        );
      case mapScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: mapScreen),
          builder: (_) => VietnamMapScreen(),
        );
      case exampleMapScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: exampleMapScreen),
          builder: (_) => const ExampleMapScreen(),
        );
      case offlineMbtilesMapScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: offlineMbtilesMapScreen),
          builder: (_) => const OfflineMbtilesMapScreen(),
        );
      case flutterMapOsmScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: flutterMapOsmScreen),
          builder: (_) => const FlutterMapOsmScreen(),
        );
      case isolateParseScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: isolateParseScreen),
          builder: (_) => IsolateJsonParsingScreen(),
        );
      case smartLoadmoreScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: smartLoadmoreScreen),
          builder: (_) => SmartLoadmoreScreen(),
        );
      case qrScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: qrScreen),
          builder: (_) => QRViewExample(),
        );
      case qrOverlaysDemoScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: qrOverlaysDemoScreen),
          builder: (_) => const QrOverlaysDemoScreen(),
        );
      case tapBuilderDemoScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: tapBuilderDemoScreen),
          builder: (_) => const TapBuilderTestScreen(),
        );
      case keyboardTextFieldDemoScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: keyboardTextFieldDemoScreen),
          builder: (_) => const KeyboardTextFieldExampleScreen(),
        );
      case engineRenderingDemoScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: engineRenderingDemoScreen),
          builder: (_) => const EngineRenderingExampleScreen(),
        );
      case engineViewportTransformDemoScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: engineViewportTransformDemoScreen),
          builder: (_) => const EngineViewportTransformExampleScreen(),
        );
      case swipeDecision:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: swipeDecision),
          builder: (_) => const SwipeDecisionScreen(),
        );
      case luxuryCardStackDemoScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: luxuryCardStackDemoScreen),
          builder: (_) => const LuxuryCardStackTestScreen(),
        );
      case webViewScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: webViewScreen),
          builder: (_) => WebViewScreen(),
        );
      case streetViewScreen:
        final args = settings.arguments as Map<String, dynamic>?;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: streetViewScreen),
          builder: (_) => StreetViewScreen(
            initialLat: args?['lat'],
            initialLng: args?['lng'],
          ),
        );
      case excellScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: excellScreen),
          builder: (_) => const ExcelScreen(),
        );

      // Sliver Appbar
      case sliverAppbarCollapsingHeaderHero:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverAppbarCollapsingHeaderHero),
          builder: (_) => CollapsingHeaderPage(),
        );
      case sliverAppbarPersistentHeaderTabbar:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverAppbarPersistentHeaderTabbar),
          builder: (_) => SliverAppbarPersistentHeaderTabbar(),
        );
      case sliverAnimationListWrapperExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverAnimationListWrapperExample),
          builder: (_) => SliverAnimationListWrapperExample(),
        );
      case sliverParalaxSticky:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverParalaxSticky),
          builder: (_) => SliverParallaxStickyPage(),
        );
      case sliverMasonryGrid:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverMasonryGrid),
          builder: (_) => MasonrySliverGridPage(),
        );
      case sliverEmptyState:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverEmptyState),
          builder: (_) => SliverEmptyStatePage(),
        );
      case sliverHeaderAnimationPage:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverHeaderAnimationPage),
          builder: (_) => HeaderAnimationPage(),
        );
      case sliverEffects:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverEffects),
          builder: (_) => SliverEffectsPage(),
        );
      case sliverCollapseToFAB:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverCollapseToFAB),
          builder: (_) => SliverCollapseToFABExample(),
        );
      case sliverPullToRefreshPage:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverPullToRefreshPage),
          builder: (_) => SliverPullToRefreshPage(),
        );
      case sliverTimeLinePage:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverTimeLinePage),
          builder: (_) => SliverTimelinePage(),
        );
      case scrollSpySliverViewExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: scrollSpySliverViewExample),
          builder: (_) => ScrollSpySliverViewExample(),
        );
      case stickyHeaderExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: stickyHeaderExample),
          builder: (_) => StickyHeaderExample(),
        );
      case sliverOnboardingWithContentExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverOnboardingWithContentExample),
          builder: (_) => SliverOnboardingWithContentExample(),
        );
      case sliverMapPreviewExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverMapPreviewExample),
          builder: (_) => SliverMapPreviewExample(),
        );
      case sliverFadeSearchHeaderExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sliverFadeSearchHeaderExample),
          builder: (_) => FadeSearchBarSliverExample(),
        );
      case visibilityDetectorExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: visibilityDetectorExample),
          builder: (_) => VisibilityDetectorDemo(),
        );
      case sfCartesianChartPage:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sfCartesianChartPage),
          builder: (_) => SFCartesianChartPage(),
        );
      case sfSparkBarChartPage:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sfSparkBarChartPage),
          builder: (_) => SFSparkBarChartPage(),
        );
      case sfCircularChartPage:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sfCircularChartPage),
          builder: (_) => SFCircularChartPage(),
        );
      case sfPyramidChartPage:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: sfPyramidChartPage),
          builder: (_) => SFPyramidChartPage(),
        );
      case flutter3dScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: flutter3dScreen),
          builder: (_) => Flutter3dScreen(),
        );
      case scene3dTestScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: scene3dTestScreen),
          builder: (_) => const Scene3dTestScreen(),
        );
      case houseViewerScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: houseViewerScreen),
          builder: (_) => const HouseViewerScreen(),
        );
      case jsonRpcScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: jsonRpcScreen),
          builder: (_) => const JsonRpcScreen(),
        );

      case indicatorExampleScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: indicatorExampleScreen),
          builder: (_) => IndicatorExampleScreen(),
        );
      case dropWaterIndicator:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: dropWaterIndicator),
          builder: (_) => const IndicatorDemoPage(kind: IndicatorKind.dropWater),
        );
      case iceCreamIndicator:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: iceCreamIndicator),
          builder: (_) => const IndicatorDemoPage(kind: IndicatorKind.iceCream),
        );
      case fetchMoreIndicator:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: fetchMoreIndicator),
          builder: (_) => const IndicatorDemoPage(kind: IndicatorKind.fetchMore),
        );
      case dropWaterLottieRefreshIndicator:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: dropWaterLottieRefreshIndicator),
          builder: (_) => const IndicatorDemoPage(kind: IndicatorKind.lottie),
        );
      case arrowDownIndicator:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: arrowDownIndicator),
          builder: (_) => const IndicatorDemoPage(kind: IndicatorKind.arrowDown),
        );
      case homeRefreshIndicator:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: homeRefreshIndicator),
          builder: (_) => const IndicatorDemoPage(kind: IndicatorKind.home),
        );
      case scrollPhysicScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: scrollPhysicScreen),
          builder: (_) => ScrollPhysicScreen(),
        );
      case alwaysBounceScrollPhysicsExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: alwaysBounceScrollPhysicsExample),
          builder: (_) => const ScrollEffectPage(effect: ScrollEffect.alwaysBounce),
        );
      case noScrollPhysicExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: noScrollPhysicExample),
          builder: (_) => const ScrollEffectPage(effect: ScrollEffect.locked),
        );
      case noBounceScrollPhysicsExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: noBounceScrollPhysicsExample),
          builder: (_) => const ScrollEffectPage(effect: ScrollEffect.noBounce),
        );
      case reversedScrollPhysicsExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: reversedScrollPhysicsExample),
          builder: (_) => const ScrollEffectPage(effect: ScrollEffect.reversed),
        );
      case rubberBandScrollPhysicsExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: rubberBandScrollPhysicsExample),
          builder: (_) => const ScrollEffectPage(effect: ScrollEffect.rubberBand),
        );
      case slowDownScrollPhysicsExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: slowDownScrollPhysicsExample),
          builder: (_) => const ScrollEffectPage(effect: ScrollEffect.slow),
        );
      case snappingScrollPhysicsExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: snappingScrollPhysicsExample),
          builder: (_) => const ScrollEffectPage(effect: ScrollEffect.snap),
        );
      case rubberSpringBackPhysicsExample:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: rubberSpringBackPhysicsExample),
          builder: (_) => const ScrollEffectPage(effect: ScrollEffect.springBack),
        );
      case camerawesome:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: camerawesome),
          builder: (_) => CameraWeSomeScreen(),
        );
      case login:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: login),
          builder: (_) => LoginScreen(),
        );
      case newLogin:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: newLogin),
          builder: (_) => const LoginPage(),
        );
      case settingTextThemeScreen:
        final param = arguments.data as Map;
        return SlideRightRoute(
          routeSettings: RouteSettings(name: settingTextThemeScreen),
          builder: (_) => SettingTextThemeScreen(
            role: param['role'],
          ),
        );
      case newsScreen:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: newsScreen),
          builder: (_) => const NewsScreen(),
        );
      case googleMapOffline:
        return SlideRightRoute(
          routeSettings: RouteSettings(name: googleMapOffline),
          builder: (_) => const GoogleMapOfflineScreen(),
        );
      case defaultRoute:
      default:
        return SlideRightRoute(routeSettings: RouteSettings(name: defaultRoute), builder: (_) => TestScreen());
    }
  }
}

class SlideRightRoute extends PageRouteBuilder {
  final WidgetBuilder builder;
  final RouteSettings? routeSettings;
  final bool vertical;

  SlideRightRoute({required this.builder, this.routeSettings, this.vertical = false})
      : super(
          settings: routeSettings,
          pageBuilder: (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
          ) {
            return builder(context);
          },
          transitionsBuilder: (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
            Widget child,
          ) {
            final offsetAnimation = Tween<Offset>(begin: Offset(0.0, 0.1), end: Offset.zero).chain(CurveTween(curve: Curves.easeOut)).animate(animation);

            final opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).chain(CurveTween(curve: Curves.easeOut)).animate(animation);
            // const begin = Offset(1.0, 0.0);
            // const end = Offset.zero;
            // const curve = Curves.ease;

            // var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
            // var offsetAnimation = animation.drive(tween);

            // return SlideTransition(
            //   position: offsetAnimation,
            //   child: child,
            // );
            // return StoryPageContainerBuilder(
            //   animation: animation,
            //   settings: StoryContainerSettings(
            //       buttonData: StoryButtonData(
            //           storyId: '2',
            //           storyPages: [builder(context)],
            //           child: child,
            //           segmentDuration: [
            //             Duration(milliseconds: 600),
            //           ]),
            //       allButtonDatas: [],
            //       tapPosition: Offset.zero,
            //       storyListScrollController: ScrollController()),
            //   // settings: storyContainerSettings,
            // );
            // return StoryPage3DTransform().transform(context, child, animation, child);
            // return SlideTransition(
            //   position: offsetAnimation,
            //   child: FadeTransition(
            //     opacity: opacityAnimation,
            //     child: child,
            //   ),
            // );
            return SlideTransition(
              position: Tween<Offset>(
                begin: vertical ? Offset(0.0, 1.0) : Offset(1.0, 0.0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: Curves.fastOutSlowIn,
                ),
              ),
              child: child,
            );
          },
        );
}

class StoryRoute extends ModalRoute {
  final Duration? duration;
  final StoryContainerSettings storyContainerSettings;

  StoryRoute({
    this.duration,
    required this.storyContainerSettings,
  });

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return StoryPageContainerBuilder(
      animation: animation,
      settings: storyContainerSettings,
    );
  }

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => duration ?? kThemeAnimationDuration;

  @override
  bool get barrierDismissible => false;

  @override
  bool get opaque => false;
}
