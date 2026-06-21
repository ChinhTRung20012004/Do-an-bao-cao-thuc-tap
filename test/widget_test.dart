// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:room_tro_manager/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  testWidgets('App shows login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Quản lý phòng trọ'), findsOneWidget);
  });

  testWidgets('Can switch to sign up screen', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Chưa có tài khoản? Đăng ký'));
    await tester.pump();

    expect(find.text('Đăng ký tài khoản'), findsOneWidget);
  });

  testWidgets('Can switch to forgot password screen', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pump();

    expect(find.text('Khôi phục mật khẩu'), findsOneWidget);
  });

  testWidgets('Can open admin login screen from hidden link', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập với tư cách quản trị viên'));
    await tester.pumpAndSettle();

    expect(find.text('Khu vực quản trị'), findsOneWidget);

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.text('Admin Dashboard'), findsOneWidget);
    expect(find.text('Tài khoản'), findsOneWidget);
    expect(find.text('Báo cáo'), findsOneWidget);
  });

  testWidgets('Can open admin account list and detail actions', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập với tư cách quản trị viên'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tài khoản'));
    await tester.pumpAndSettle();

    expect(find.text('Quản lý tài khoản hệ thống'), findsOneWidget);
    expect(find.text('Nguyễn Văn A'), findsOneWidget);

    await tester.tap(find.text('Nguyễn Văn A'));
    await tester.pumpAndSettle();

    expect(find.text('Khoá tài khoản'), findsOneWidget);
    expect(find.text('Reset mật khẩu'), findsOneWidget);
  });

  testWidgets('Can open admin violation reports list and detail actions', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập với tư cách quản trị viên'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Báo cáo'));
    await tester.pumpAndSettle();

    expect(find.text('Quản lý báo cáo vi phạm'), findsOneWidget);
    expect(find.text('Nguyễn Minh T'), findsOneWidget);

    await tester.tap(find.text('Nguyễn Minh T'));
    await tester.pumpAndSettle();

    expect(find.text('Ẩn bài đăng'), findsOneWidget);
    expect(find.text('Khoá tài khoản vi phạm'), findsOneWidget);
    expect(find.text('Đánh dấu đã xử lý'), findsOneWidget);
  });

  testWidgets('Can open admin finance screen and export actions', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập với tư cách quản trị viên'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tài chính'));
    await tester.pumpAndSettle();

    expect(find.text('Tài chính hệ thống'), findsOneWidget);
    expect(find.byKey(const ValueKey('finance_date_filter')), findsOneWidget);
    expect(find.byKey(const ValueKey('finance_owner_filter')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('finance_export_excel')),
      400,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.byKey(const ValueKey('finance_export_excel')), findsOneWidget);
    expect(find.byKey(const ValueKey('finance_export_pdf')), findsOneWidget);
  });

  testWidgets('Can open admin push notification screen and send a notification', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập với tư cách quản trị viên'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Thông báo'));
    await tester.pumpAndSettle();

    expect(find.text('Soạn và gửi thông báo đến người dùng'), findsOneWidget);
    expect(find.byKey(const ValueKey('push_title_field')), findsOneWidget);
    expect(find.byKey(const ValueKey('push_content_field')), findsOneWidget);
    expect(find.byKey(const ValueKey('push_audience_selector')), findsOneWidget);
    expect(find.byKey(const ValueKey('push_send_now_button')), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('push_title_field')), 'Thông báo test');
    await tester.enterText(find.byKey(const ValueKey('push_content_field')), 'Nội dung test');
    await tester.tap(find.text('Chỉ Người thuê'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('push_send_now_button')));
    await tester.pumpAndSettle();

    expect(find.text('Đã gửi thông báo ngay'), findsOneWidget);
    expect(find.byKey(const ValueKey('push_history_count')), findsOneWidget);
    expect(find.text('Tổng thông báo đã gửi: 4'), findsOneWidget);
  });

  testWidgets('Can open admin settings screen and manage admin settings', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập với tư cách quản trị viên'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();

    expect(find.text('Cài đặt Admin'), findsOneWidget);
    expect(find.byKey(const ValueKey('admin_settings_new_admin_name')), findsOneWidget);
    expect(find.byKey(const ValueKey('admin_settings_new_admin_email')), findsOneWidget);
    expect(find.byKey(const ValueKey('admin_settings_add_admin_button')), findsOneWidget);
    expect(find.byKey(const ValueKey('admin_settings_logout_button')), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('admin_settings_new_admin_name')), 'Quản trị viên 3');
    await tester.enterText(find.byKey(const ValueKey('admin_settings_new_admin_email')), 'admin3@roomtro.com');
    await tester.tap(find.byKey(const ValueKey('admin_settings_add_admin_button')));
    await tester.pumpAndSettle();

    expect(find.text('Quản trị viên 3'), findsOneWidget);

    await tester.drag(find.byType(Scrollable).last, const Offset(0, -500));
    await tester.pumpAndSettle();

      await tester.drag(find.byType(Scrollable).last, const Offset(0, -500));
      await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('admin_settings_support_phone')), findsOneWidget);
    expect(find.byKey(const ValueKey('admin_settings_support_email')), findsOneWidget);
    expect(find.byKey(const ValueKey('admin_settings_save_support_button')), findsOneWidget);

    expect(find.text('Điều khoản sử dụng'), findsOneWidget);
    expect(find.text('Log hoạt động hệ thống'), findsOneWidget);
  });

  testWidgets('Login allows access to dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
  });

  testWidgets('Rooms screen shows detailed room management', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Phòng'));
    await tester.pumpAndSettle();

    expect(find.text('Quản lý phòng'), findsOneWidget);
    expect(find.text('Phòng 101'), findsOneWidget);
  });

  testWidgets('Rooms screen includes quick search and status filters', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Phòng'));
    await tester.pumpAndSettle();

    expect(find.text('Tìm kiếm nhanh'), findsOneWidget);
    expect(find.text('Đã thuê'), findsWidgets);
  });

  testWidgets('Can open room detail and add new room', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Phòng'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chi tiết').first);
    await tester.pumpAndSettle();

    expect(find.text('Chi tiết phòng'), findsOneWidget);

    await tester.tap(find.text('Thêm phòng'));
    await tester.pumpAndSettle();

    expect(find.text('Thông tin phòng'), findsOneWidget);
  });

  testWidgets('Can open bill creation screen', (WidgetTester tester) async {
    await tester.pumpWidget(const RoomTroApp());

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hóa đơn'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tạo hóa đơn'));
    await tester.pumpAndSettle();

    expect(find.text('Thông tin hóa đơn'), findsOneWidget);
  });
}
