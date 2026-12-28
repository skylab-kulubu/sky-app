import 'dart:developer';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sky_app/core/constants/app_colors.dart';
import 'package:sky_app/core/constants/app_icons.dart';
import 'package:sky_app/core/constants/app_paddings.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/core/services/api_exception.dart';
import 'package:sky_app/core/services/media_service.dart';
import 'package:sky_app/core/widgets/cover_picker.dart';
import 'package:sky_app/core/widgets/app_icon.dart';
import 'package:sky_app/core/widgets/section_header.dart';
import 'package:sky_app/core/widgets/settings_tile.dart';
import 'package:sky_app/core/widgets/sky_button.dart';
import 'package:sky_app/core/widgets/sky_tag_editor.dart';
import 'package:sky_app/core/widgets/sky_text_field.dart';
import 'package:sky_app/core/widgets/tile_group.dart';
import 'package:sky_app/features/calendar/presentation/widgets/event_option_sheet.dart';
import 'package:sky_app/features/home/data/models/core_news.dart';
import 'package:sky_app/features/home/data/models/news_capabilities.dart';
import 'package:sky_app/features/home/data/models/news_item.dart';
import 'package:sky_app/features/home/data/services/news_service.dart';
import 'package:sky_app/features/home/presentation/providers/news_provider.dart';

part 'news_edit_pagemodel.dart';

/// Haber ya da duyuru oluşturma ve düzenleme; kayıt core'un haber akışına
/// gidiyor (`/v1/news`): taslak yazılıp onaya gönderiliyor, YK ise kendi
/// gönderdiğini hemen onaylıyor. Kapak core'a `news_image` olarak yükleniyor.
/// Yayınlanan sürümü CMS'e core yazıyor.
class NewsEditPage extends StatefulWidget {
  const NewsEditPage({super.key, this.item, this.core});

  /// Düzenlenen haberin okunan hâli (CMS); oluştururken `null`.
  final NewsItem? item;

  /// Düzenlenen haberin core kaydı (sürüm, tür); [item] ile birlikte.
  final CoreNews? core;

  static Future<void> open(
    BuildContext context, {
    NewsItem? item,
    CoreNews? core,
  }) {
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => NewsEditPage(item: item, core: core),
      ),
    );
  }

  @override
  State<NewsEditPage> createState() => _NewsEditPageState();
}

class _NewsEditPageState extends NewsEditPagemodel {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(pageTitle),
        leading: IconButton(
          icon: const AppIcon(AppIcons.arrowBack),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: ListView(
        padding: AppPaddings.mainPaddingAll,
        children: [
          if (canChoosePublishOptions) ...[
            const SectionHeader('Yayın', isFirst: true),
            _publishOptions(context),
            if (isAnnouncement) _hint(context, announcementHint),
          ],
          SectionHeader('Görsel', isFirst: !canChoosePublishOptions),
          CoverPicker(
            image: image,
            imageUrl: currentImageUrl,
            onTap: onPickImage,
            label: 'Görsel seç (isteğe bağlı)',
          ),
          if (hasImage) ...[
            const SizedBox(height: AppSizes.bigSpace),
            SkyTextField(
              controller: altController,
              hintText: 'Görselde ne var? (ekran okuyucular için)',
              minLines: 1,
              maxLines: 3,
              onChanged: (_) => onFormChanged(),
            ),
            const SizedBox(height: AppSizes.bigSpace),
            TileGroup(
              children: [
                SettingsTile(
                  icon: AppIcons.delete,
                  iconColor: AppColors.red,
                  title: 'Görseli Kaldır',
                  onTap: onRemoveImage,
                ),
              ],
            ),
          ],
          const SectionHeader('Bilgiler'),
          SkyTextField(
            controller: titleController,
            hintText: 'Başlık',
            inputFormatters: [
              LengthLimitingTextInputFormatter(NewsEditPagemodel.titleLimit),
            ],
            onChanged: (_) => onFormChanged(),
          ),
          const SizedBox(height: AppSizes.bigSpace),
          SkyTextField(
            controller: summaryController,
            hintText: 'Özet (listede görünür)',
            minLines: 2,
            maxLines: 4,
            inputFormatters: [
              LengthLimitingTextInputFormatter(NewsEditPagemodel.summaryLimit),
            ],
            onChanged: (_) => onFormChanged(),
          ),
          const SizedBox(height: AppSizes.bigSpace),
          SkyTextField(
            controller: bodyController,
            hintText: 'Metin',
            minLines: 6,
            maxLines: 20,
            onChanged: (_) => onFormChanged(),
          ),
          const SectionHeader('Etiketler'),
          SkyTagEditor(
            tags: tags,
            controller: tagInputController,
            hintText: 'Etiket ekle (ör. Etkinlik)',
            onChanged: onTagsChanged,
          ),
          _hint(context, approvalHint),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: AppPaddings.mainPaddingAll,
        child: SkyButton(
          text: submitLabel,
          isLoading: isSaving,
          onPressed: canSubmit ? onSubmit : null,
        ),
      ),
    );
  }

  Widget _publishOptions(BuildContext context) {
    return TileGroup(
      children: [
        SettingsTile(
          icon: AppIcons.announcement,
          iconColor: AppColors.orange,
          title: 'Tür',
          value: isAnnouncement ? 'Duyuru' : 'Haber',
          trailingIcon: AppIcons.chevronRight,
          onTap: onChooseKind,
        ),
        SettingsTile(
          icon: AppIcons.users2,
          iconColor: AppColors.blue,
          title: 'Yayınlayan',
          value: ownerLabel,
          // Tek seçenek varsa değiştirilecek bir şey yok.
          trailingIcon: ownerOptions.length > 1 ? AppIcons.chevronRight : null,
          onTap: onChooseOwner,
        ),
      ],
    );
  }

  /// Grubun altındaki küçük açıklama.
  Widget _hint(BuildContext context, String text) {
    return Padding(
      padding: AppPaddings.sectionHeader.copyWith(top: AppSizes.midSpace),
      child: Text(
        text,
        style: context.textTheme.bodySmall?.copyWith(
          color: context.textTertiary,
        ),
      ),
    );
  }
}
