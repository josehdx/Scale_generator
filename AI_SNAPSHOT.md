# Scale_generator — Project Snapshot (stack=Flutter / Dart, mode=sliced)

## Project Overview & Stack Summary

- **Repository:** `Scale_generator`
- **Detected Stack:** `Flutter / Dart` (`flutter`)
- **Tracked/Text Files Scanned:** `429` files (65758.5 KB excluding build/cache/binary/secrets)
- **Top File Types:** `.dart` (93), `.json` (51), `(no ext)` (41), `.txt` (26), `.swift` (25), `.xcconfig` (18), `.xml` (15), `.plist` (14)

## Git Status, Recent Commits & Redacted Env
```

-- git log -n 8 --oneline --
c30dad5 sync
7a4c916 sync
6b39cfa sync
6019647 sync
b972ae3 last fix
c737d1f tab_sting_fix
d3003a2 graddle update
726ae2b updates
```

## Project File Tree (Filtered)
```
  .flutter-plugins-dependencies                                    7647 bytes
  .gitignore                                                        703 bytes
  .metadata                                                        1706 bytes
  README.md                                                         635 bytes
  analysis_options.yaml                                            1575 bytes
  benchmark.gp                                                    17615 bytes
  benchmark.mid                                                   11831 bytes
  convert_midi.py                                                  2452 bytes
  devtools_options.yaml                                             184 bytes
  evaluate.py                                                      6011 bytes
  instructions.md                                                   872 bytes
  pubspec.yaml                                                      661 bytes
  run_eval.sh                                                       184 bytes
  android/.gitignore                                                253 bytes
  android/build.gradle.kts                                         1093 bytes
  android/gradle.properties                                         300 bytes
  android/gradlew                                                  4971 bytes
  android/gradlew.bat                                              2404 bytes
  android/local.properties                                          117 bytes
  android/settings.gradle.kts                                       770 bytes
  android/app/build.gradle.kts                                     1730 bytes
  android/app/src/debug/AndroidManifest.xml                         378 bytes
  android/app/src/main/AndroidManifest.xml                         2201 bytes
  android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java     2375 bytes
  android/app/src/main/kotlin/com/example/tab_generator/MainActivity.kt      127 bytes
  android/app/src/main/res/drawable/launch_background.xml           434 bytes
  android/app/src/main/res/drawable-v21/launch_background.xml       438 bytes
  android/app/src/main/res/values/styles.xml                        996 bytes
  android/app/src/main/res/values-night/styles.xml                  995 bytes
  android/app/src/profile/AndroidManifest.xml                       378 bytes
  android/gradle/wrapper/gradle-wrapper.jar                       53636 bytes
  android/gradle/wrapper/gradle-wrapper.properties                  202 bytes
  assets/guitar.sf2                                            32319396 bytes
  bin/audit_midi.dart                                             11760 bytes
  bin/run_verification.dart                                        4056 bytes
  ios/.gitignore                                                    569 bytes
  ios/Podfile                                                      1391 bytes
  ios/Flutter/AppFrameworkInfo.plist                                720 bytes
  ios/Flutter/Debug.xcconfig                                        107 bytes
  ios/Flutter/Generated.xcconfig                                    671 bytes
  ios/Flutter/Release.xcconfig                                      109 bytes
  ios/Flutter/flutter_export_environment.sh                         710 bytes
  ios/Flutter/ephemeral/.swift_pm.lock                                0 bytes
  ios/Flutter/ephemeral/flutter_lldb_helper.py                     1276 bytes
  ios/Flutter/ephemeral/flutter_lldbinit                            108 bytes
  ios/Flutter/ephemeral/flutter_native_integration.env              521 bytes
  ios/Flutter/ephemeral/Packages/.packages/FlutterFramework/Package.swift      464 bytes
  ios/Flutter/ephemeral/Packages/.packages/FlutterFramework/Sources/FlutterFramework/FlutterFramework.swift       38 bytes
  ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift     1475 bytes
  ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Sources/FlutterGeneratedPluginSwiftPackage/FlutterGeneratedPluginSwiftPackage.swift       38 bytes
  ios/Runner/AppDelegate.swift                                      539 bytes
  ios/Runner/GeneratedPluginRegistrant.h                            378 bytes
  ios/Runner/GeneratedPluginRegistrant.m                           1231 bytes
  ios/Runner/Info.plist                                            2224 bytes
  ios/Runner/Runner-Bridging-Header.h                                38 bytes
  ios/Runner/SceneDelegate.swift                                     76 bytes
  ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json      2519 bytes
  ios/Runner/Assets.xcassets/LaunchImage.imageset/Contents.json      391 bytes
  ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md         336 bytes
  ios/Runner/Base.lproj/LaunchScreen.storyboard                    2377 bytes
  ios/Runner/Base.lproj/Main.storyboard                            1605 bytes
  ios/Runner.xcodeproj/project.pbxproj                            25866 bytes
  ios/Runner.xcodeproj/project.xcworkspace/contents.xcworkspacedata      135 bytes
  ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist      238 bytes
  ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/WorkspaceSettings.xcsettings      226 bytes
  ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved     1685 bytes
  ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme      4717 bytes
  ios/Runner.xcworkspace/contents.xcworkspacedata                   152 bytes
  ios/Runner.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist      238 bytes
  ios/Runner.xcworkspace/xcshareddata/WorkspaceSettings.xcsettings      226 bytes
  ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved     1685 bytes
  ios/RunnerTests/RunnerTests.swift                                 285 bytes
  lib/main.dart                                                     712 bytes
  lib/scale_engine.dart                                           16143 bytes
  lib/models/gp_beat.dart                                          1298 bytes
  lib/models/gp_note.dart                                          4905 bytes
  lib/models/gp_score.dart                                         1390 bytes
  lib/models/gp_track.dart                                         2593 bytes
  lib/models/lick_preset.dart                                      6532 bytes
  lib/models/master_bar_event.dart                                 2781 bytes
  lib/models/motif_token.dart                                        99 bytes
  lib/models/param_ranges.dart                                     1279 bytes
  lib/models/preset_migrations.dart                                1932 bytes
  lib/models/preset_sanitizer.dart                                 6569 bytes
  lib/models/scale_catalog.dart                                   17117 bytes
  lib/models/studio_systems.dart                                   1522 bytes
  lib/screens/gpx_tab_screen.dart                                 37223 bytes
  lib/screens/saved_presets_screen.dart                           37709 bytes
  lib/screens/tab_generator_screen.dart                           85905 bytes
  lib/services/gp_writer_service.dart                              9340 bytes
  lib/services/gpx_parser_service.dart                            33702 bytes
  lib/services/midi_service.dart                                   4996 bytes
  lib/services/playback_scheduler.dart                            11269 bytes
  lib/services/preset_storage_service.dart                        11918 bytes
  lib/services/recent_files_service.dart                           3198 bytes
  lib/utils/accent_grouping.dart                                   5275 bytes
  lib/utils/direction_rules.dart                                   2230 bytes
  lib/utils/field_validators.dart                                  2583 bytes
  lib/utils/gp_timeline.dart                                      16410 bytes
  lib/utils/lick_length.dart                                       2303 bytes
  lib/utils/midi_comparator.dart                                   3817 bytes
  lib/utils/note_trainer_helper.dart                               9208 bytes
  lib/utils/nps_profile.dart                                       2666 bytes
  lib/utils/pitch_curve.dart                                       4157 bytes
  lib/utils/play_order.dart                                        3252 bytes
  lib/utils/studio_control_rules.dart                             13528 bytes
  lib/utils/tab_sequence_builder.dart                             21158 bytes
  lib/utils/time_signature.dart                                    1094 bytes
  lib/widgets/interactive_fretboard.dart                          10886 bytes
  lib/widgets/interactive_tab_display.dart                        31590 bytes
  lib/widgets/playback_control_bar.dart                           26677 bytes
  lib/widgets/gpx_viewer/gpx_recent_files_view.dart                2469 bytes
  lib/widgets/gpx_viewer/gpx_seek_bar.dart                         3765 bytes
  lib/widgets/gpx_viewer/gpx_track_menu.dart                       7603 bytes
  lib/widgets/studio/formatting_section.dart                      11878 bytes
  lib/widgets/studio/note_trainer_section.dart                     7381 bytes
  lib/widgets/studio/nps_editor.dart                               4232 bytes
  lib/widgets/studio/pathways_section.dart                        10431 bytes
  lib/widgets/studio/scale_picker_field.dart                      11277 bytes
  lib/widgets/studio/studio_components.dart                       20598 bytes
  lib/widgets/studio/studio_dialogs.dart                           4087 bytes
  lib/widgets/studio/tab_output_section.dart                       5178 bytes
  lib/widgets/studio/theory_section.dart                          15263 bytes
  linux/.gitignore                                                   18 bytes
  linux/CMakeLists.txt                                             4765 bytes
  linux/flutter/CMakeLists.txt                                     2815 bytes
  linux/flutter/generated_plugin_registrant.cc                      434 bytes
  linux/flutter/generated_plugin_registrant.h                       303 bytes
  linux/flutter/generated_plugins.cmake                             766 bytes
  linux/runner/CMakeLists.txt                                       974 bytes
  linux/runner/main.cc                                              180 bytes
  linux/runner/my_application.cc                                   5465 bytes
  linux/runner/my_application.h                                     451 bytes
  macos/.gitignore                                                   89 bytes
  macos/Podfile                                                    1365 bytes
  macos/Flutter/Flutter-Debug.xcconfig                              125 bytes
  macos/Flutter/Flutter-Release.xcconfig                            127 bytes
  macos/Flutter/GeneratedPluginRegistrant.swift                     615 bytes
  macos/Flutter/ephemeral/.swift_pm.lock                              0 bytes
  macos/Flutter/ephemeral/Flutter-Generated.xcconfig                566 bytes
  macos/Flutter/ephemeral/flutter_export_environment.sh             674 bytes
  macos/Flutter/ephemeral/flutter_native_integration.env            494 bytes
  macos/Flutter/ephemeral/Packages/.packages/FlutterFramework/Package.swift      464 bytes
  macos/Flutter/ephemeral/Packages/.packages/FlutterFramework/Sources/FlutterFramework/FlutterFramework.swift       38 bytes
  macos/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift     1477 bytes
  macos/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Sources/FlutterGeneratedPluginSwiftPackage/FlutterGeneratedPluginSwiftPackage.swift       38 bytes
  macos/Runner/AppDelegate.swift                                    311 bytes
  macos/Runner/DebugProfile.entitlements                            418 bytes
  macos/Runner/Info.plist                                          1060 bytes
  macos/Runner/MainFlutterWindow.swift                              388 bytes
  macos/Runner/Release.entitlements                                 310 bytes
  macos/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json     1291 bytes
  macos/Runner/Base.lproj/MainMenu.xib                            23729 bytes
  macos/Runner/Configs/AppInfo.xcconfig                             612 bytes
  macos/Runner/Configs/Debug.xcconfig                                77 bytes
  macos/Runner/Configs/Release.xcconfig                              79 bytes
  macos/Runner/Configs/Warnings.xcconfig                            580 bytes
  macos/Runner.xcodeproj/project.pbxproj                          33628 bytes
  macos/Runner.xcodeproj/project.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist      238 bytes
  macos/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme     4595 bytes
  macos/Runner.xcworkspace/contents.xcworkspacedata                 224 bytes
  macos/Runner.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist      238 bytes
  macos/RunnerTests/RunnerTests.swift                               290 bytes
  packages/flutter_midi_pro/.gitignore                              541 bytes
  packages/flutter_midi_pro/.metadata                              1265 bytes
  packages/flutter_midi_pro/.pubignore                              277 bytes
  packages/flutter_midi_pro/CHANGELOG.md                          13849 bytes
  packages/flutter_midi_pro/LICENSE                                1079 bytes
  packages/flutter_midi_pro/README.md                             10040 bytes
  packages/flutter_midi_pro/analysis_options.yaml                   235 bytes
  packages/flutter_midi_pro/pubspec.yaml                            814 bytes
  packages/flutter_midi_pro/android/.gitignore                      266 bytes
  packages/flutter_midi_pro/android/build.gradle                   5052 bytes
  packages/flutter_midi_pro/android/gradlew                        8763 bytes
  packages/flutter_midi_pro/android/gradlew.bat                    2966 bytes
  packages/flutter_midi_pro/android/settings.gradle                  38 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/hash_key.txt     1531 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.ninja_deps   151888 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.ninja_log     1637 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/CMakeCache.txt    17330 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/additional_project_files.txt        0 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/android_gradle_build.json     3510 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/android_gradle_build_mini.json     3072 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/build.ninja    34693 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/build_file_index.txt      113 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/cmake_install.cmake     1904 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/compile_commands.json     1014 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/metadata_generation_command.txt     1395 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/prefab_config.json       40 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/symbol_folder_index.txt      130 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.cmake/api/v1/query/client-agp/cache-v2        0 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.cmake/api/v1/query/client-agp/cmakeFiles-v1        0 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.cmake/api/v1/query/client-agp/codemodel-v2        0 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.cmake/api/v1/reply/cache-v2-24d567cf8a747c593642.json    27358 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.cmake/api/v1/reply/cmakeFiles-v1-aa2e49cc458837b00e4b.json    29619 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.cmake/api/v1/reply/codemodel-v2-3feeadd2c4d00f2798a5.json     1131 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.cmake/api/v1/reply/directory-.-RelWithDebInfo-f5ebdc15457944623624.json      154 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.cmake/api/v1/reply/index-2026-12-15T18-27-21-0800.json     1642 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/.cmake/api/v1/reply/target-native-lib-RelWithDebInfo-418f13956b6eb3e4f655.json     5700 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/CMakeFiles/CMakeOutput.log    45230 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/CMakeFiles/TargetDirectories.txt      456 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/CMakeFiles/cmake.check_cache       85 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/CMakeFiles/rules.ninja     2853 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/CMakeFiles/3.22.1-g37088a8/CMakeCCompiler.cmake     3710 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/CMakeFiles/3.22.1-g37088a8/CMakeCXXCompiler.cmake     6746 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/CMakeFiles/3.22.1-g37088a8/CMakeSystem.cmake      459 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/CMakeFiles/3.22.1-g37088a8/CompilerIdC/CMakeCCompilerId.c    24853 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/arm64-v8a/CMakeFiles/3.22.1-g37088a8/CompilerIdCXX/CMakeCXXCompilerId.cpp    24597 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.ninja_deps   151412 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.ninja_log     1647 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/CMakeCache.txt    17344 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/additional_project_files.txt        0 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/android_gradle_build.json     3554 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/android_gradle_build_mini.json     3116 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/build.ninja    34839 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/build_file_index.txt      113 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/cmake_install.cmake     1906 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/compile_commands.json     1041 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/metadata_generation_command.txt     1405 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/prefab_config.json       40 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/symbol_folder_index.txt      132 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.cmake/api/v1/query/client-agp/cache-v2        0 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.cmake/api/v1/query/client-agp/cmakeFiles-v1        0 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.cmake/api/v1/query/client-agp/codemodel-v2        0 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.cmake/api/v1/reply/cache-v2-c911a2a4918cc4fb7961.json    27370 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.cmake/api/v1/reply/cmakeFiles-v1-2fa56aa684e28e9948c1.json    29631 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.cmake/api/v1/reply/codemodel-v2-1c7cd6324691a686f50a.json     1133 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.cmake/api/v1/reply/directory-.-RelWithDebInfo-f5ebdc15457944623624.json      154 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.cmake/api/v1/reply/index-2026-12-15T18-27-23-0191.json     1642 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/.cmake/api/v1/reply/target-native-lib-RelWithDebInfo-dd8628deda22b2ae089c.json     5761 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/CMakeFiles/CMakeOutput.log    48390 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/CMakeFiles/TargetDirectories.txt      462 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/CMakeFiles/cmake.check_cache       85 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/CMakeFiles/rules.ninja     2859 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/CMakeFiles/3.22.1-g37088a8/CMakeCCompiler.cmake     3706 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/CMakeFiles/3.22.1-g37088a8/CMakeCXXCompiler.cmake     6742 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/CMakeFiles/3.22.1-g37088a8/CMakeSystem.cmake      459 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/CMakeFiles/3.22.1-g37088a8/CompilerIdC/CMakeCCompilerId.c    24853 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/armeabi-v7a/CMakeFiles/3.22.1-g37088a8/CompilerIdCXX/CMakeCXXCompilerId.cpp    24597 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/.ninja_deps   151728 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/.ninja_log     1607 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/CMakeCache.txt    17309 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/additional_project_files.txt        0 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/android_gradle_build.json     3444 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/android_gradle_build_mini.json     3006 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/build.ninja    34543 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/build_file_index.txt      113 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/cmake_install.cmake     1901 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/compile_commands.json     1010 bytes
  packages/flutter_midi_pro/android/.cxx/RelWithDebInfo/464u6qe1/x86_64/metadata_generation_command.txt     1380 bytes
  ... (179 additional files omitted from tree)
```

## Source & Config Snapshot (15/94 files, mode=sliced)
### `pubspec.yaml` (661 bytes, 36 lines)
```yaml
    1: name: tab_generator
    2: description: Tab Generator Studio application.
    3: publish_to: 'none'
    4: 
    5: environment:
    6:   sdk: '>=3.0.0 <4.0.0'
    7: 
    8: dependencies:
    9:   flutter:
   10:     sdk: flutter
   11:   
   12:   # Audio and MIDI (Local Native Plugin)
   13:   flutter_midi_pro:
   14:     path: ./packages/flutter_midi_pro
   15:   
   16:   # File Management & Storage
   17:   file_picker: ^8.0.0
   18:   shared_preferences: ^2.3.2
   19:   share_plus: ^10.0.2
   20:   path_provider: ^2.1.2
   21:   # GPX Parsing
   22:   archive: ^3.6.1
   23:   xml: ^6.5.0
   24: 
   25: dev_dependencies:
   26:   flutter_test:
   27:     sdk: flutter
   28:   flutter_lints: ^3.0.0
   29: 
   30: flutter:
   31:   uses-material-design: true
   32: 
   33:   # Ensure your SoundFont is properly bundled here
   34:   assets:
   35:     - assets/
   36:     - assets/guitar.sf2
```

### `analysis_options.yaml` (1575 bytes, 38 lines)
```yaml
    1: # This file configures the analyzer, which statically analyzes Dart code to
    2: # check for errors, warnings, and lints.
    3: #
    4: # The issues identified by the analyzer are surfaced in the UI of Dart-enabled
    5: # IDEs (https://dart.dev/tools#ides-and-editors). The analyzer can also be
    6: # invoked from the command line by running `flutter analyze`.
    7: 
    8: # The following line activates a set of recommended lints for Flutter apps,
    9: # packages, and plugins designed to encourage good coding practices.
   10: analyzer:
   11:   exclude:
   12:     - build/**
   13:     - android/**
   14:     - ios/**
   15:     - web/**
   16:     - windows/**
   17:     - macos/**
   18:     - linux/**
   19:     - packages/**/example/**
   20: include: package:flutter_lints/flutter.yaml
   21: 
   22: linter:
   23:   # The lint rules applied to this project can be customized in the
   24:   # section below to disable rules from the `package:flutter_lints/flutter.yaml`
   25:   # included above or to enable additional rules. A list of all available lints
   26:   # and their documentation is published at https://dart.dev/lints.
   27:   #
   28:   # Instead of disabling a lint rule for the entire project in the
   29:   # section below, it can also be suppressed for a single line of code
   30:   # or a specific dart file by using the `// ignore: name_of_lint` and
   31:   # `// ignore_for_file: name_of_lint` syntax on the line or in the file
   32:   # producing the lint.
   33:   rules:
   34:     # avoid_print: false  # Uncomment to disable the `avoid_print` rule
   35:     # prefer_single_quotes: true  # Uncomment to enable the `prefer_single_quotes` rule
   36: 
   37: # Additional information about this file can be found at
   38: # https://dart.dev/guides/language/analysis-options
```

### `README.md` (635 bytes, 17 lines)
```markdown
    1: # tab_generator
    2: 
    3: A new Flutter project.
    4: 
    5: ## Getting Started
    6: 
    7: This project is a starting point for a Flutter application.
    8: 
    9: A few resources to get you started if this is your first Flutter project:
   10: 
   11: - [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
   12: - [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
   13: - [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)
   14: 
   15: For help getting started with Flutter development, view the
   16: [online documentation](https://docs.flutter.dev/), which offers tutorials,
   17: samples, guidance on mobile development, and a full API reference.
```

### `lib/main.dart` (712 bytes, 27 lines)
```dart
    1: import 'package:flutter/material.dart';
    2: import 'screens/tab_generator_screen.dart';
    3: 
    4: void main() {
    5:   WidgetsFlutterBinding.ensureInitialized();
    6:   runApp(const TabGeneratorApp());
    7: }
    8: 
    9: class TabGeneratorApp extends StatelessWidget {
   10:   const TabGeneratorApp({super.key});
   11: 
   12:   @override
   13:   Widget build(BuildContext context) {
   14:     return MaterialApp(
   15:       title: 'Tab Generator Studio',
   16:       debugShowCheckedModeBanner: false,
   17:       theme: ThemeData(
   18:         primarySwatch: Colors.blue,
   19:         useMaterial3: true,
   20:         brightness: Brightness.dark,
   21:         scaffoldBackgroundColor: const Color(0xFF121212),
   22:         canvasColor: const Color(0xFF121212),
   23:       ),
   24:       home: const TabGeneratorScreen(),
   25:     );
   26:   }
   27: }
```

### `android/app/build.gradle.kts` (1730 bytes, 49 lines)
```kotlin
    1: plugins {
    2:     id("com.android.application")
    3:     // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    4:     id("dev.flutter.flutter-gradle-plugin")
    5: }
    6: 
    7: android {
    8:     namespace = "com.example.tab_generator"
    9:     compileSdk = 36
   10:     ndkVersion = flutter.ndkVersion
   11: 
   12:     compileOptions {
   13:         sourceCompatibility = JavaVersion.VERSION_17
   14:         targetCompatibility = JavaVersion.VERSION_17
   15:     }
   16: 
   17:     defaultConfig {
   18:         // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
   19:         applicationId = "com.example.tab_generator"
   20:         // You can update the following values to match your application needs.
   21:         // For more information, see: https://flutter.dev/to/review-gradle-config.
   22:         minSdk = flutter.minSdkVersion
   23:         targetSdk = 36
   24:         // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
   25:         // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
   26:         // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
   27:         // flag during build.
   28:         versionCode = flutter.versionCode
   29:         versionName = flutter.versionName
   30:     }
   31: 
   32:     buildTypes {
   33:         release {
   34:             // TODO: Add your own signing config for the release build.
   35:             // Signing with the debug keys for now, so `flutter run --release` works.
   36:             signingConfig = signingConfigs.getByName("debug")
   37:         }
   38:     }
   39: }
   40: 
   41: kotlin {
   42:     compilerOptions {
   43:         jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
   44:     }
   45: }
   46: 
   47: flutter {
   48:     source = "../.."
   49: }
```

### `ios/Runner/Info.plist` (2224 bytes, 70 lines)
```xml
    1: <?xml version="1.0" encoding="UTF-8"?>
    2: <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    3: <plist version="1.0">
    4: <dict>
    5: 	<key>CADisableMinimumFrameDurationOnPhone</key>
    6: 	<true/>
    7: 	<key>CFBundleDevelopmentRegion</key>
    8: 	<string>$(DEVELOPMENT_LANGUAGE)</string>
    9: 	<key>CFBundleDisplayName</key>
   10: 	<string>Tab Generator</string>
   11: 	<key>CFBundleExecutable</key>
   12: 	<string>$(EXECUTABLE_NAME)</string>
   13: 	<key>CFBundleIdentifier</key>
   14: 	<string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
   15: 	<key>CFBundleInfoDictionaryVersion</key>
   16: 	<string>6.0</string>
   17: 	<key>CFBundleName</key>
   18: 	<string>tab_generator</string>
   19: 	<key>CFBundlePackageType</key>
   20: 	<string>APPL</string>
   21: 	<key>CFBundleShortVersionString</key>
   22: 	<string>$(FLUTTER_BUILD_NAME)</string>
   23: 	<key>CFBundleSignature</key>
   24: 	<string>????</string>
   25: 	<key>CFBundleVersion</key>
   26: 	<string>$(FLUTTER_BUILD_NUMBER)</string>
   27: 	<key>LSRequiresIPhoneOS</key>
   28: 	<true/>
   29: 	<key>UIApplicationSceneManifest</key>
   30: 	<dict>
   31: 		<key>UIApplicationSupportsMultipleScenes</key>
   32: 		<false/>
   33: 		<key>UISceneConfigurations</key>
   34: 		<dict>
   35: 			<key>UIWindowSceneSessionRoleApplication</key>
   36: 			<array>
   37: 				<dict>
   38: 					<key>UISceneClassName</key>
   39: 					<string>UIWindowScene</string>
   40: 					<key>UISceneConfigurationName</key>
   41: 					<string>flutter</string>
   42: 					<key>UISceneDelegateClassName</key>
   43: 					<string>$(PRODUCT_MODULE_NAME).SceneDelegate</string>
   44: 					<key>UISceneStoryboardFile</key>
   45: 					<string>Main</string>
   46: 				</dict>
   47: 			</array>
   48: 		</dict>
   49: 	</dict>
   50: 	<key>UIApplicationSupportsIndirectInputEvents</key>
   51: 	<true/>
   52: 	<key>UILaunchStoryboardName</key>
   53: 	<string>LaunchScreen</string>
   54: 	<key>UIMainStoryboardFile</key>
   55: 	<string>Main</string>
   56: 	<key>UISupportedInterfaceOrientations</key>
   57: 	<array>
   58: 		<string>UIInterfaceOrientationPortrait</string>
   59: 		<string>UIInterfaceOrientationLandscapeLeft</string>
   60: 		<string>UIInterfaceOrientationLandscapeRight</string>
   61: 	</array>
   62: 	<key>UISupportedInterfaceOrientations~ipad</key>
   63: 	<array>
   64: 		<string>UIInterfaceOrientationPortrait</string>
   65: 		<string>UIInterfaceOrientationPortraitUpsideDown</string>
   66: 		<string>UIInterfaceOrientationLandscapeLeft</string>
   67: 		<string>UIInterfaceOrientationLandscapeRight</string>
   68: 	</array>
   69: </dict>
   70: </plist>
```

### `devtools_options.yaml` (184 bytes, 3 lines)
```yaml
    1: description: This file stores settings for Dart & Flutter DevTools.
    2: documentation: https://docs.flutter.dev/tools/devtools/extensions#configure-extension-enablement-states
    3: extensions:
```

### `instructions.md` (872 bytes, 14 lines)
```markdown
    1: # Agent Objective: 1:1 MIDI Playback Parity
    2: 
    3: Your goal is to achieve flawless playback alignment between our Flutter app's internal engine and official Guitar Pro MIDI output. 
    4: 
    5: I have generated `ground_truth.json` using the official software. 
    6: I have executed our headless Dart test to generate `flutter_output.json`.
    7: 
    8: ## Your Task
    9: 1. Run `python evaluate.py`.
   10: 2. Analyze the terminal output to identify timing drifts, missing notes, or incorrect pitch bend envelopes.
   11: 3. Modify the Dart parsing engine (`lib/services/gpx_parser_service.dart`) or the Dart playback timeline logic (`lib/screens/gpx_tab_screen.dart`).
   12: 4. Re-run the headless flutter test to generate a new `flutter_output.json` (I have mapped this to a local shell script `./generate_test_json.sh`).
   13: 5. Run `python evaluate.py` again.
   14: 6. Repeat this loop autonomously until `evaluate.py` exits with code 0.
```

### `lib/scale_engine.dart` (16143 bytes, 440 lines)
```dart
    1: // [atomic:stage2_scale_catalog]
    2: import 'dart:math';
    3: 
    4: import 'models/scale_catalog.dart';
    5: 
    6: /// How well a notes-per-string run matches what was asked for.
    7: ///
    8: /// The run is built upward in pitch from the lowest requested string and stops
    9: /// at fret 24, so a high start fret can leave strings short. A profile with too
   10: /// few notes for the string spacing can also skip scale notes between strings.
   11: class NpsFit {
   12:   /// String number -> notes asked for.
   13:   final Map<int, int> requested;
   14: 
   15:   /// String number -> notes actually produced.
   16:   final Map<int, int> generated;
   17: 
   18:   /// One entry per place where scale notes are skipped between two strings:
   19:   /// `[lowerPitchedString, higherPitchedString, skippedScaleNotes]`.
   20:   final List<List<int>> gaps;
   21: 
   22:   const NpsFit(this.requested, this.generated, this.gaps);
   23: 
   24:   int get requestedTotal => requested.values.fold(0, (int a, int b) => a + b);
   25:   int get generatedTotal => generated.values.fold(0, (int a, int b) => a + b);
   26:   bool get isShort => generatedTotal < requestedTotal;
   27:   bool get hasGaps => gaps.isNotEmpty;
   28:   int get skippedTotal => gaps.fold(0, (int a, List<int> g) => a + g[2]);
   29: 
   30:   /// Strings that got fewer notes than requested, lowest number first.
   31:   List<int> get shortStrings => [
   32:         for (final MapEntry<int, int> e in requested.entries)
   33:           if ((generated[e.key] ?? 0) < e.value) e.key
   34:       ]..sort();
   35: }
   36: 
   37: /// How the motif builder's tokens land on the strings of the current position.
   38: /// A token such as L4 asks for the 4th note of a string; when that string has
   39: /// fewer notes the generator repeats the string's last note.
   40: class MotifFit {
   41:   /// Notes the motif produces over all string pairs.
   42:   final int total;
   43: 
   44:   /// How many of them repeat a string's last note because the string is short.
   45:   final int clamped;
   46: 
   47:   /// The tokens that were clamped somewhere, e.g. ["L4", "H4"].
   48:   final List<String> clampedTokens;
   49: 
   50:   const MotifFit(this.total, this.clamped, this.clampedTokens);
   51: }
   52: 
   53: class ScaleEngine {
   54:   final Map<String, int> noteMap = {
   55:     'C': 0, 'C#': 1, 'D': 2, 'D#': 3, 'E': 4, 'F': 5,
   56:     'F#': 6, 'G': 7, 'G#': 8, 'A': 9, 'A#': 10, 'B': 11
   57:   };
   58: 
   59:   final Map<String, List<int>> scaleFormulas = ScaleCatalog.formulas;
   60: 
   61:   Map<int, int> openStrings = {1: 64, 2: 59, 3: 55, 4: 50, 5: 45, 6: 40};
   62: 
   63:   final Map<String, Map<int, int>> tunings = {
   64:     'Standard E': {1: 64, 2: 59, 3: 55, 4: 50, 5: 45, 6: 40},
   65:     'Drop D': {1: 64, 2: 59, 3: 55, 4: 50, 5: 45, 6: 38},
   66:     'Eb Standard': {1: 63, 2: 58, 3: 54, 4: 49, 5: 44, 6: 39},
   67:     'D Standard': {1: 62, 2: 57, 3: 53, 4: 48, 5: 43, 6: 38},
   68:   };
   69: 
   70:   /// Switches the open-string pitches used by every generator below.
   71:   /// Returns false (and leaves the tuning unchanged) for an unknown name.
   72:   bool setTuning(String tuningName) {
   73:     final t = tunings[tuningName];
   74:     if (t == null) return false;
   75:     openStrings = t;
   76:     return true;
   77:   }
   78: 
   79:   Map<int, List<int>> getScaleNotesBox(String key, String scale, int startFret, List<int> targetStrings) {
   80:     int rootPc = noteMap[key] ?? 0;
   81:     List<int> scalePcs = (scaleFormulas[scale] ?? []).map((step) => (rootPc + step) % 12).toList();
   82: 
   83:     Map<int, List<int>> boxDict = {};
   84:     for (int stringNum in targetStrings) {
   85:       int openMidi = openStrings[stringNum]!;
   86:       List<int> stringFrets = [];
   87:       for (int fret = startFret; fret < startFret + 4; fret++) {
   88:         if (fret <= 24 && scalePcs.contains((openMidi + fret) % 12)) stringFrets.add(fret);
   89:       }
   90:       boxDict[stringNum] = stringFrets;
   91:     }
   92:     return boxDict;
   93:   }
   94: 
   95:   Map<int, List<int>> getScaleNotes3NPS(String key, String scale, int startFret, List<int> targetStrings) {
   96:     return _buildAscendingNPSBox(key, scale, startFret, targetStrings, List.filled(6, 3));
   97:   }
   98: 
   99:   Map<int, List<int>> getScaleNotesCustomNPS(String key, String scale, int startFret, List<int> targetStrings, List<int> npsProfile) {
  100:     return _buildAscendingNPSBox(key, scale, startFret, targetStrings, npsProfile);
  101:   }
  102: 
  103:   Map<int, List<int>> _buildAscendingNPSBox(String key, String scale, int startFret, List<int> targetStrings, List<int> npsProfile) {
  104:     int rootPc = noteMap[key] ?? 0;
  105:     List<int> scalePcs = (scaleFormulas[scale] ?? []).map((step) => (rootPc + step) % 12).toList();
  106:     Map<int, List<int>> boxDict = {};
  107:     int lastMinPitch = -1;
  108: 
  109:     // Sorted COPY: the old `targetStrings..sort(...)` reordered the caller's list.
  110:     final List<int> orderedStrings = List<int>.of(targetStrings)..sort((a, b) => b.compareTo(a));
  111:     for (int stringNum in orderedStrings) {
  112:       int openMidi = openStrings[stringNum]!;
  113:       List<int> stringFrets = [];
  114:       
  115:       int fret = (lastMinPitch != -1) ? max(0, lastMinPitch + 1 - openMidi) : startFret;
  116:       int targetNotes = npsProfile.length == 6 ? npsProfile[stringNum - 1] : 3;
  117: 
  ... (260 middle lines omitted in --sliced mode) ...
  378:     for (int i = 0; i < sequence.length; i++) {
  379:       result.add(sequence[i]);
  380:       if ((i + 1) % interval == 0) {
  381:         for (int b = 0; b < breakLen; b++) {
  382:           result.add([-1, -1]);
  383:         }
  384:       }
  385:     }
  386:     return result;
  387:   }
  388: 
  389:   String renderAsciiTab(
  390:     List<List<int>> noteSequence, {
  391:     required int notesPerMeasure,
  392:     required String rhythmLabel,
  393:     required String nps,
  394:     int measuresPerSystem = 1,
  395:     int beatsPerMeasure = 4,
  396:     int tempo = 120,
  397:     String? timeSignatureLabel,
  398:   }) {
  399:     int notesPerSystem = notesPerMeasure * (measuresPerSystem <= 0 ? 999 : measuresPerSystem);
  400:     Map<int, String> stringLabels = {1: 'e', 2: 'B', 3: 'G', 4: 'D', 5: 'A', 6: 'E'};
  401:     
  402:     List<String> outputLines = [
  403:       "Tempo: $tempo BPM ($nps Notes/Sec)", 
  404:       "Time Signature: ${timeSignatureLabel ?? '$beatsPerMeasure/4'}", 
  405:       "Rhythm: $rhythmLabel", 
  406:       ""
  407:     ];
  408: 
  409:     for (int sysStart = 0; sysStart < noteSequence.length; sysStart += notesPerSystem) {
  410:       int sysEnd = min(sysStart + notesPerSystem, noteSequence.length);
  411:       List<List<int>> systemNotes = noteSequence.sublist(sysStart, sysEnd);
  412:       
  413:       Map<int, String> systemGrid = {for (int s = 1; s <= 6; s++) s: "${stringLabels[s]}|"};
  414:       
  415:       for (int idx = 0; idx < systemNotes.length; idx++) {
  416:         var note = systemNotes[idx];
  417:         if (idx > 0 && idx % notesPerMeasure == 0) {
  418:           for (int s = 1; s <= 6; s++) {
  419:             systemGrid[s] = "${systemGrid[s]}|";
  420:           }
  421:         }
  422:         int colWidth = (note[0] != -1 && note[1] >= 10) ? 4 : 3;
  423:         for (int s = 1; s <= 6; s++) {
  424:           if (s == note[0]) {
  425:             systemGrid[s] = "${systemGrid[s]}-${note[1]}-";
  426:           } else {
  427:             systemGrid[s] = systemGrid[s]! + ("-" * colWidth);
  428:           }
  429:         }
  430:       }
  431:       
  432:       for (int s = 1; s <= 6; s++) {
  433:         systemGrid[s] = "${systemGrid[s]}|";
  434:         outputLines.add(systemGrid[s]!);
  435:       }
  436:       outputLines.add("");
  437:     }
  438:     return outputLines.join("\n");
  439:   }
  440: }
```

### `lib/models/gp_beat.dart` (1298 bytes, 47 lines)
```dart
    1: import 'gp_note.dart';
    2: 
    3: enum StrumDirection { none, down, up }
    4: 
    5: class GpBeat {
    6:   final List<GpNote> notes;
    7: 
    8:   /// Duration in quarter notes (swing already applied when the bar swings).
    9:   final double duration;
   10: 
   11:   /// Written duration in quarter notes, before swing.
   12:   final double? unswungDuration;
   13:   final StrumDirection strumDirection;
   14:   final int voiceIndex;
   15: 
   16:   const GpBeat({
   17:     required this.notes,
   18:     required this.duration,
   19:     this.unswungDuration,
   20:     this.strumDirection = StrumDirection.none,
   21:     this.voiceIndex = 0,
   22:   });
   23: 
   24:   factory GpBeat.rest({double duration = 0.25, int voiceIndex = 0}) => GpBeat(
   25:         notes: [GpNote.rest(duration: duration)],
   26:         duration: duration,
   27:         unswungDuration: duration,
   28:         voiceIndex: voiceIndex,
   29:       );
   30: 
   31:   factory GpBeat.single(GpNote note, {double? duration, int voiceIndex = 0}) => GpBeat(
   32:         notes: [note],
   33:         duration: duration ?? note.duration,
   34:         unswungDuration: duration ?? note.duration,
   35:         voiceIndex: voiceIndex,
   36:       );
   37: 
   38:   bool get isRest => notes.isEmpty || notes.every((n) => n.isRest);
   39:   bool get isChord => notes.where((n) => !n.isRest).length > 1;
   40: 
   41:   GpNote? noteOnString(int stringNum) {
   42:     for (final n in notes) {
   43:       if (n.stringNum == stringNum) return n;
   44:     }
   45:     return null;
   46:   }
   47: }
```

### `lib/models/gp_note.dart` (4905 bytes, 181 lines)
```dart
    1: /// Types of guitar slides supported in Guitar Pro tabs.
    2: enum SlideType {
    3:   none,
    4:   intoFromBelow,
    5:   intoFromAbove,
    6:   outDownwards,
    7:   outUpwards,
    8:   legato,
    9:   shift,
   10: }
   11: 
   12: /// Types of harmonics.
   13: enum HarmonicType {
   14:   none,
   15:   natural,
   16:   artificial,
   17:   pinch,
   18: }
   19: 
   20: /// A single point on a bend envelope curve.
   21: class BendPoint {
   22:   /// Normalised position inside the note, 0.0 (attack) .. 1.0 (end).
   23:   final double position;
   24: 
   25:   /// Pitch offset in semitones (1.0 = one semitone, 2.0 = full-step bend).
   26:   final double offset;
   27: 
   28:   const BendPoint({
   29:     required this.position,
   30:     required this.offset,
   31:   });
   32: 
   33:   @override
   34:   String toString() => 'BendPoint(pos: $position, offset: $offset)';
   35: }
   36: 
   37: /// Pitch bend metadata for guitar string bends and release curves.
   38: class GpBend {
   39:   final double maximumPitchOffset;
   40:   final List<BendPoint> envelope;
   41: 
   42:   const GpBend({
   43:     required this.maximumPitchOffset,
   44:     required this.envelope,
   45:   });
   46: 
   47:   bool get hasRelease {
   48:     if (envelope.length < 2) return false;
   49:     double maxVal = 0.0;
   50:     for (final p in envelope) {
   51:       if (p.offset > maxVal) maxVal = p.offset;
   52:     }
   53:     final double finalVal = envelope.last.offset;
   54:     return maxVal > 0.25 && finalVal < maxVal - 0.25;
   55:   }
   56: 
   57:   @override
   58:   String toString() => 'GpBend(max: $maximumPitchOffset, points: ${envelope.length})';
   59: }
   60: 
   61: /// Vibrato modulation parameters for sustained notes.
   62: class GpVibrato {
   63:   final double amplitude;
   64:   final double frequency;
   65: 
   66:   const GpVibrato({
   67:     this.amplitude = 1.0,
   68:     this.frequency = 5.0,
   69:   });
   70: 
   71:   @override
   72:   String toString() => 'GpVibrato(amp: $amplitude, freq: $frequency)';
   73: }
   74: 
   75: /// A parsed Guitar Pro note with complete expressive technique metadata.
   76: ///
   77: /// * [stringNum] is the DISPLAY string: 1 = highest-pitched string of the
   78: ///   track (so a 4-string bass uses 1..4, a 7-string guitar uses 1..7).
   79: /// * [pitch] is the SOUNDING MIDI pitch. Tuning, capo and harmonics are
   80: ///   already resolved by the parser; playback must not transpose it again.
   81: /// * [isTie] is true only for the tie DESTINATION (the note that continues a
   82: ///   previous one and must not be re-attacked). The tie origin is a normal note.
   83: class GpNote {
   84:   final int stringNum;
   85:   final int fretNum;
   86:   final int pitch;
   87:   final double duration;
   88:   final bool isTie;
   89:   final bool isTieOrigin;
   90:   final bool isLetRing;
   91:   final bool isMuted;
   92:   final bool isPalmMute;
   93: 
   94:   /// True for the destination of a hammer-on / pull-off (not picked).
   95:   final bool isLegato;
   96: 
   97:   /// True for the note that starts a hammer-on / pull-off.
   98:   final bool isHopoOrigin;
   99:   final bool isGhost;
  100:   final bool isTap;
  101:   final bool isPercussion;
  102:   final HarmonicType harmonicType;
  103:   final SlideType slideType;
  104:   final GpBend? bend;
  105:   final GpVibrato? vibrato;
  106: 
  107:   const GpNote({
  108:     required this.stringNum,
  109:     required this.fretNum,
  110:     this.pitch = -1,
  111:     this.duration = 0.25,
  112:     this.isTie = false,
  113:     this.isTieOrigin = false,
  114:     this.isLetRing = false,
  115:     this.isMuted = false,
  116:     this.isPalmMute = false,
  117:     this.isLegato = false,
  ... (1 middle lines omitted in --sliced mode) ...
  119:     this.isGhost = false,
  120:     this.isTap = false,
  121:     this.isPercussion = false,
  122:     this.harmonicType = HarmonicType.none,
  123:     this.slideType = SlideType.none,
  124:     this.bend,
  125:     this.vibrato,
  126:   });
  127: 
  128:   factory GpNote.rest({double duration = 0.25}) => GpNote(
  129:         stringNum: -1,
  130:         fretNum: -1,
  131:         pitch: -1,
  132:         duration: duration,
  133:       );
  134: 
  135:   GpNote copyWith({double? duration}) => GpNote(
  136:         stringNum: stringNum,
  137:         fretNum: fretNum,
  138:         pitch: pitch,
  139:         duration: duration ?? this.duration,
  140:         isTie: isTie,
  141:         isTieOrigin: isTieOrigin,
  142:         isLetRing: isLetRing,
  143:         isMuted: isMuted,
  144:         isPalmMute: isPalmMute,
  145:         isLegato: isLegato,
  146:         isHopoOrigin: isHopoOrigin,
  147:         isGhost: isGhost,
  148:         isTap: isTap,
  149:         isPercussion: isPercussion,
  150:         harmonicType: harmonicType,
  151:         slideType: slideType,
  152:         bend: bend,
  153:         vibrato: vibrato,
  154:       );
  155: 
  156:   bool get isRest => stringNum == -1 || fretNum == -1;
  157: 
  158:   int operator [](int index) {
  159:     if (index == 0) return stringNum;
  160:     if (index == 1) return fretNum;
  161:     throw RangeError.index(index, this, 'GpNote only indexes 0 (stringNum) and 1 (fretNum)');
  162:   }
  163: 
  164:   List<int> toRaw() => [stringNum, fretNum];
  165: 
  166:   @override
  167:   String toString() {
  168:     if (isRest) return 'GpNote.rest(dur: $duration)';
  169:     return 'GpNote(s: $stringNum, f: $fretNum, p: $pitch, dur: $duration'
  170:         '${isTie ? ', tie' : ''}'
  171:         '${isGhost ? ', ghost' : ''}'
  172:         '${isTap ? ', tap' : ''}'
  173:         '${isLegato ? ', hopo' : ''}'
  174:         '${slideType != SlideType.none ? ', ${slideType.name}' : ''}'
  175:         '${harmonicType != HarmonicType.none ? ', harmonic' : ''}'
  176:         '${isPalmMute ? ', PM' : ''}'
  177:         '${isMuted ? ', mute' : ''}'
  178:         '${bend != null ? ', bend' : ''}'
  179:         '${vibrato != null ? ', vib' : ''})';
  180:   }
  181: }
```

### `lib/models/gp_score.dart` (1390 bytes, 52 lines)
```dart
    1: import 'gp_track.dart';
    2: import 'master_bar_event.dart';
    3: 
    4: /// Parsed result of a Guitar Pro (.gp) file.
    5: class GpScore {
    6:   /// The original file name of the parsed file.
    7:   final String fileName;
    8: 
    9:   /// The permanent local file path to the copied .gp file
   10:   final String filePath;
   11: 
   12:   /// Song title from the GPIF `<Title>` element.
   13:   final String title;
   14: 
   15:   /// Artist name from the GPIF `<Artist>` element.
   16:   final String artist;
   17: 
   18:   /// Initial tempo in BPM.
   19:   final int tempo;
   20: 
   21:   /// Sixteenth notes in the first measure.
   22:   final int notesPerMeasure;
   23: 
   24:   /// One entry per written master bar (tempo map, time signatures, repeats).
   25:   final List<MasterBarEvent> masterBars;
   26: 
   27:   /// Master-bar indices in PLAYBACK order, with repeats and alternate endings
   28:   /// unrolled. Equal to 0..n-1 when the song has no repeats.
   29:   final List<int> playOrder;
   30: 
   31:   /// Ordered list of parsed tracks.
   32:   final List<GpTrack> tracks;
   33: 
   34:   const GpScore({
   35:     required this.fileName,
   36:     required this.filePath,
   37:     required this.title,
   38:     required this.artist,
   39:     required this.tempo,
   40:     required this.notesPerMeasure,
   41:     this.masterBars = const [],
   42:     this.playOrder = const [],
   43:     required this.tracks,
   44:   });
   45: 
   46:   /// Cleanly formats the title and artist for the UI
   47:   String get songTitleFormatted {
   48:     if (title.isEmpty) return artist;
   49:     if (artist.isEmpty) return title;
   50:     return '$title - $artist';
   51:   }
   52: }
```

### `lib/models/gp_track.dart` (2593 bytes, 83 lines)
```dart
    1: import 'gp_beat.dart';
    2: import 'gp_note.dart';
    3: 
    4: /// Data model and enumerations shared by the GP Viewer feature.
    5: 
    6: /// Three-state loop mode for GP playback.
    7: enum LoopMode {
    8:   /// Play once to the end and stop.
    9:   off,
   10: 
   11:   /// Loop the entire active track continuously.
   12:   all,
   13: 
   14:   /// Loop strictly between selectionStart and selectionEnd.
   15:   selection,
   16: }
   17: 
   18: /// A parsed Guitar Pro track: metadata + ordered list of [GpBeat]s.
   19: ///
   20: /// * [id]                – Track identifier (index string).
   21: /// * [name]              – Human-readable track name (e.g. "Lead Guitar").
   22: /// * [beats]             – Beats in WRITTEN order (repeats are not unrolled;
   23: ///                         see `GpScore.playOrder`). Every master bar owns at
   24: ///                         least one beat, so [measureEndIndices] has exactly
   25: ///                         one entry per master bar.
   26: /// * [measureEndIndices] – Index of the last beat of each master bar.
   27: /// * [tuning]            – Open-string MIDI pitches, LOWEST string first
   28: ///                         (empty for percussion / unknown).
   29: /// * [capo]              – Capo fret (already included in note pitches).
   30: /// * [isPercussion]      – Drum track: route to MIDI channel 9.
   31: class GpTrack {
   32:   final String id;
   33:   final String name;
   34:   final List<GpBeat> beats;
   35:   final List<int> measureEndIndices;
   36:   final List<int> tuning;
   37:   final int capo;
   38:   final bool isPercussion;
   39: 
   40:   const GpTrack({
   41:     required this.id,
   42:     required this.name,
   43:     required this.beats,
   44:     this.measureEndIndices = const [],
   45:     this.tuning = const [],
   46:     this.capo = 0,
   47:     this.isPercussion = false,
   48:   });
   49: 
   50:   /// Number of tab lines to draw (6 when unknown).
   51:   int get stringCount {
   52:     if (isPercussion) return 6;
   53:     return tuning.isEmpty ? 6 : tuning.length;
   54:   }
   55: 
   56:   /// Index of the first beat of master bar [bar].
   57:   int barStartIndex(int bar) {
   58:     if (bar <= 0) return 0;
   59:     if (bar - 1 >= measureEndIndices.length) return beats.length;
   60:     return measureEndIndices[bar - 1] + 1;
   61:   }
   62: 
   63:   /// Master bar that contains [beatIndex] (binary search).
   64:   int barOfBeat(int beatIndex) {
   65:     int lo = 0;
   66:     int hi = measureEndIndices.length - 1;
   67:     while (lo < hi) {
   68:       final int mid = (lo + hi) >> 1;
   69:       if (measureEndIndices[mid] >= beatIndex) {
   70:         hi = mid;
   71:       } else {
   72:         lo = mid + 1;
   73:       }
   74:     }
   75:     return lo;
   76:   }
   77: 
   78:   /// Flattened list of all notes across beats.
   79:   List<GpNote> get allNotes => beats.expand((b) => b.notes).toList();
   80: 
   81:   /// Rhythmic durations corresponding to each beat.
   82:   List<double> get rhythms => beats.map((b) => b.duration).toList();
   83: }
```

### `lib/models/lick_preset.dart` (6532 bytes, 112 lines)
```dart
    1: // [atomic:option4_stage1_accent_grouping]
    2: import '../utils/accent_grouping.dart';
    3: import 'preset_migrations.dart';
    4: import 'studio_systems.dart';
    5: 
    6: class LickPreset {
    7:   final String id, name, key, scale, tuning, system, fragment, customNps, pathway, direction, motifString, rhythm, customRhythmString, customAccentString, accentGrouping, manualTabString, timeSignature, tabOutput;
    8:   final int startFret, tempo, measuresPerLine, breakInterval, breakLength, endRests, instrumentIndex, patternMultiplier;
    9:   final DateTime createdAt;
   10: 
   11:   LickPreset({
   12:     required this.id, required this.name, required this.key, required this.scale, required this.tuning,
   13:     required this.system, required this.fragment, required this.customNps, required this.startFret, required this.pathway,
   14:     required this.direction, required this.motifString, required this.rhythm, required this.customRhythmString,
   15:     required this.customAccentString, this.accentGrouping = AccentGrouping.autoLick, required this.manualTabString, required this.timeSignature,
   16:     required this.tempo, required this.measuresPerLine, required this.breakInterval,
   17:     required this.breakLength, required this.endRests, required this.tabOutput, required this.instrumentIndex,
   18:     required this.patternMultiplier, required this.createdAt
   19:   });
   20: 
   21:   LickPreset copyWith({
   22:     String? id, String? name, String? key, String? scale, String? tuning, String? system, String? fragment,
   23:     String? customNps, int? startFret, String? pathway, String? direction, String? motifString, String? rhythm,
   24:     String? customRhythmString, String? customAccentString, String? accentGrouping, String? manualTabString, String? timeSignature,
   25:     int? tempo, int? measuresPerLine, int? breakInterval, int? breakLength, int? endRests, String? tabOutput,
   26:     int? instrumentIndex, int? patternMultiplier, DateTime? createdAt,
   27:   }) => LickPreset(
   28:     id: id ?? this.id, name: name ?? this.name, key: key ?? this.key, scale: scale ?? this.scale,
   29:     tuning: tuning ?? this.tuning, system: system ?? this.system, fragment: fragment ?? this.fragment,
   30:     customNps: customNps ?? this.customNps, startFret: startFret ?? this.startFret, pathway: pathway ?? this.pathway,
   31:     direction: direction ?? this.direction, motifString: motifString ?? this.motifString, rhythm: rhythm ?? this.rhythm,
   32:     customRhythmString: customRhythmString ?? this.customRhythmString,
   33:     customAccentString: customAccentString ?? this.customAccentString,
   34:     accentGrouping: accentGrouping ?? this.accentGrouping,
   35:     manualTabString: manualTabString ?? this.manualTabString, timeSignature: timeSignature ?? this.timeSignature,
   36:     tempo: tempo ?? this.tempo, measuresPerLine: measuresPerLine ?? this.measuresPerLine,
   37:     breakInterval: breakInterval ?? this.breakInterval, breakLength: breakLength ?? this.breakLength,
   38:     endRests: endRests ?? this.endRests, tabOutput: tabOutput ?? this.tabOutput,
   39:     instrumentIndex: instrumentIndex ?? this.instrumentIndex,
   40:     patternMultiplier: patternMultiplier ?? this.patternMultiplier, createdAt: createdAt ?? this.createdAt,
   41:   );
   42: 
   43:   static const int minTempo = 40;
   44:   static const int maxTempo = 300;
   45: 
   46:   /// Returns a copy of this preset with an updated [tempo].
   47:   LickPreset updateTempo(int newTempo) => copyWith(tempo: newTempo);
   48: 
   49:   /// Returns a copy of this preset with an updated [tempo].
   50:   LickPreset copyWithTempo(int newTempo) => copyWith(tempo: newTempo);
   51: 
   52:   Map<String, dynamic> toJson() => {
   53:     'id': id, 'name': name, 'key': key, 'scale': scale, 'tuning': tuning, 'system': system,
   54:     'fragment': fragment, 'customNps': customNps, 'startFret': startFret, 'pathway': pathway, 'direction': direction,
   55:     'motifString': motifString, 'rhythm': rhythm, 'customRhythmString': customRhythmString,
   56:     'customAccentString': customAccentString, 'accentGrouping': accentGrouping, 'manualTabString': manualTabString, 'timeSignature': timeSignature,
   57:     'tempo': tempo, 'measuresPerLine': measuresPerLine, 'breakInterval': breakInterval,
   58:     'breakLength': breakLength, 'endRests': endRests, 'tabOutput': tabOutput, 'instrumentIndex': instrumentIndex,
   59:     'patternMultiplier': patternMultiplier, 'createdAt': createdAt.toIso8601String(),
   60:     PresetMigrations.versionKey: PresetMigrations.currentVersion,
   61:   };
   62: 
   63:   // Every field is read defensively: a value of the wrong type (hand-edited or
   64:   // imported JSON) falls back to the default instead of throwing a TypeError.
   65:   static String _s(Map<String, dynamic> j, String k, String d) {
   66:     final v = j[k];
   67:     return v is String ? v : d;
   68:   }
   69: 
   70:   static int _i(Map<String, dynamic> j, String k, int d) {
   71:     final v = j[k];
   72:     if (v is int) return v;
   73:     if (v is num) return v.toInt();
   74:     if (v is String) return int.tryParse(v) ?? d;
   75:     return d;
   76:   }
   77: 
   78:   factory LickPreset.fromJson(Map<String, dynamic> raw) {
   79:     // Old files are upgraded first (see PresetMigrations), then read defensively.
   80:     final Map<String, dynamic> json = PresetMigrations.migrate(raw);
   81:     final rawRhythm = _s(json, 'rhythm', 'Straight 16ths');
   82:     return LickPreset(
   83:       id: _s(json, 'id', ''),
   84:       name: _s(json, 'name', ''),
   85:       key: _s(json, 'key', 'C'),
   86:       scale: _s(json, 'scale', 'Minor Pentatonic'),
   87:       tuning: _s(json, 'tuning', 'Standard E'),
   88:       system: StudioSystems.migrate(_s(json, 'system', StudioSystems.fretWindow)),
   89:       fragment: _s(json, 'fragment', 'Full 6 Strings'),
   90:       customNps: _s(json, 'customNps', '3,3,3,3,3,3'),
   91:       startFret: _i(json, 'startFret', 5),
   92:       pathway: _s(json, 'pathway', 'Straight Linear'),
   93:       direction: _s(json, 'direction', 'Ascend -> Descend'),
   94:       motifString: _s(json, 'motifString', ''),
   95:       rhythm: rawRhythm == '16th' ? 'Straight 16ths' : rawRhythm,
   96:       customRhythmString: _s(json, 'customRhythmString', '16,16,8'),
   97:       customAccentString: _s(json, 'customAccentString', '1,0,0,0'),
   98:       accentGrouping: _s(json, 'accentGrouping', AccentGrouping.autoLick),
   99:       manualTabString: _s(json, 'manualTabString', '6:5, 6:8, 5:5, 5:7'),
  100:       timeSignature: _s(json, 'timeSignature', 'Auto'),
  101:       tempo: _i(json, 'tempo', 120),
  102:       measuresPerLine: _i(json, 'measuresPerLine', 1),
  103:       breakInterval: _i(json, 'breakInterval', 0),
  104:       breakLength: _i(json, 'breakLength', 4),
  105:       endRests: _i(json, 'endRests', 0),
  106:       tabOutput: _s(json, 'tabOutput', ''),
  107:       instrumentIndex: _i(json, 'instrumentIndex', 27),
  108:       patternMultiplier: _i(json, 'patternMultiplier', 1),
  109:       createdAt: DateTime.tryParse(_s(json, 'createdAt', '')) ?? DateTime.now(),
  110:     );
  111:   }
  112: }
```

### `lib/models/master_bar_event.dart` (2781 bytes, 86 lines)
```dart
    1: /// A tempo change that happens inside a bar.
    2: class TempoChange {
    3:   /// Position inside the bar, 0.0 .. 1.0.
    4:   final double ratio;
    5: 
    6:   /// Tempo in quarter-note BPM.
    7:   final double bpm;
    8: 
    9:   const TempoChange({required this.ratio, required this.bpm});
   10: 
   11:   @override
   12:   String toString() => 'TempoChange(@${(ratio * 100).toStringAsFixed(0)}% -> $bpm)';
   13: }
   14: 
   15: class MasterBarEvent {
   16:   final int barIndex;
   17: 
   18:   /// Tempo at the START of the bar (quarter-note BPM, rounded).
   19:   final int tempo;
   20:   final int numerator;
   21:   final int denominator;
   22:   final int startTick;
   23: 
   24:   /// Start of the bar in the WRITTEN (not unrolled) timeline at 100% speed.
   25:   final double startMs;
   26:   final double durationMs;
   27:   final String tripletFeel;
   28: 
   29:   /// Tempo segments of this bar, sorted by ratio; always starts at ratio 0.
   30:   /// Empty means "constant [tempo]".
   31:   final List<TempoChange> tempoChanges;
   32: 
   33:   final bool isRepeatStart;
   34:   final bool isRepeatEnd;
   35: 
   36:   /// Total number of times the repeated section is played (>= 2 when
   37:   /// [isRepeatEnd]).
   38:   final int repeatCount;
   39: 
   40:   /// 1-based pass numbers this bar belongs to (volta brackets). Empty = all.
   41:   final List<int> alternateEndings;
   42: 
   43:   const MasterBarEvent({
   44:     required this.barIndex,
   45:     required this.tempo,
   46:     required this.numerator,
   47:     required this.denominator,
   48:     required this.startTick,
   49:     required this.startMs,
   50:     required this.durationMs,
   51:     this.tripletFeel = '',
   52:     this.tempoChanges = const [],
   53:     this.isRepeatStart = false,
   54:     this.isRepeatEnd = false,
   55:     this.repeatCount = 0,
   56:     this.alternateEndings = const [],
   57:   });
   58: 
   59:   int get sixteenthCount => (numerator * (16 / denominator)).round();
   60: 
   61:   /// Bar length in quarter notes.
   62:   double get quarters => numerator * (4.0 / denominator);
   63: 
   64:   /// Tempo in force at the end of the bar (carried into the next bar).
   65:   double get endTempo => tempoChanges.isEmpty ? tempo.toDouble() : tempoChanges.last.bpm;
   66: 
   67:   /// Converts an offset from the bar start (in quarter notes) to milliseconds
   68:   /// at 100% speed, honouring tempo changes inside the bar. Offsets past the
   69:   /// end of the bar continue at the last tempo.
   70:   double quartersToMs(double q) {
   71:     if (q <= 0) return 0.0;
   72:     final List<TempoChange> segs =
   73:         tempoChanges.isEmpty ? [TempoChange(ratio: 0, bpm: tempo.toDouble())] : tempoChanges;
   74:     final double total = quarters;
   75:     double ms = 0.0;
   76:     for (int k = 0; k < segs.length; k++) {
   77:       final double segStart = segs[k].ratio * total;
   78:       final double segEnd = (k + 1 < segs.length) ? segs[k + 1].ratio * total : double.infinity;
   79:       if (q <= segStart) break;
   80:       final double overlapEnd = q < segEnd ? q : segEnd;
   81:       final double bpm = segs[k].bpm <= 0 ? 120.0 : segs[k].bpm;
   82:       ms += (overlapEnd - segStart) * (60000.0 / bpm);
   83:     }
   84:     return ms;
   85:   }
   86: }
```

