import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:sky_app/core/constants/app_icons.dart';
import 'package:sky_app/core/widgets/app_icon.dart';
import 'package:sky_app/core/widgets/page_message.dart';
import 'package:sky_app/features/notification/data/models/notification_model.dart';
import 'package:sky_app/features/notification/data/services/notification_service.dart';
import 'package:sky_app/features/notification/presentation/widgets/notification_detail_sheet.dart';
import 'package:sky_app/features/notification/presentation/widgets/notification_tile.dart';

part 'notification_pagemodel.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends NotificationPagemodel {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bildirimler'),
        leading: IconButton(
          icon: const AppIcon(AppIcons.arrowBack),
          onPressed: () => context.pop(),
        ),
      ),
      body: notifications.isEmpty
          ? const PageMessage(
              icon: AppIcons.bellOff,
              title: 'Bildirim Yok',
              message: 'Yeni bir şey olduğunda burada göreceksin.',
            )
          : _list(),
    );
  }

  Widget _list() {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(
        vertical: NotificationPagemodel._listVerticalPadding,
      ),
      itemCount: notifications.length,
      separatorBuilder: (_, _) =>
          const SizedBox(height: NotificationPagemodel._itemGap),
      itemBuilder: (context, index) => NotificationTile(
        item: notifications[index],
        onTap: () => openNotification(index),
      ),
    );
  }
}
