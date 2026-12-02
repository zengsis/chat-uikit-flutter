import 'media_message_source.dart';
import 'package:path/path.dart' as p;
import 'package:tencent_cloud_chat_sdk/enum/message_elem_type.dart';
import 'package:tencent_cloud_chat_sdk/models/v2_tim_message.dart'
    if (dart.library.html) 'package:tencent_cloud_chat_sdk/web/compatible_models/v2_tim_message.dart';
import 'package:tencent_cloud_chat_sdk/models/v2_tim_video_elem.dart'
    if (dart.library.html) 'package:tencent_cloud_chat_sdk/web/compatible_models/v2_tim_video_elem.dart';
import 'media_message_metadata.dart';

/// 文件消息只在预览时适配为视频，保留原消息的发送、下载及转发语义。
V2TimMessage? fileVideoPreview(V2TimMessage message, String localPath) {
  final name = MediaMessageMetadata.fileName(
      message.cloudCustomData, message.fileElem?.fileName);
  final extension = p.extension(name).toLowerCase();
  if (!const {
    '.mp4',
    '.mov',
    '.m4v',
    '.avi',
    '.wmv',
    '.flv',
    '.mkv',
    '.webm',
    '.3gp'
  }.contains(extension)) {
    return null;
  }
  final preview = V2TimMessage.fromJson(message.toJson());
  // 本地文件已经下载完成，不拿文件消息 ID 查询视频消息的在线地址。
  preview.msgID = null;
  preview.id = null;
  preview.elemType = MessageElemType.V2TIM_ELEM_TYPE_VIDEO;
  preview.fileElem = null;
  preview.cloudCustomData =
      MediaMessageMetadata.merge(message.cloudCustomData, fileName: name);
  preview.videoElem = V2TimVideoElem(
      videoPath: localPath,
      localVideoUrl: localPath,
      videoType: extension.substring(1));
  return preview;
}

/// SDK 缓存路径可能没有后缀；本地播放器需要保留原始视频扩展名。
Future<V2TimMessage?> prepareFileVideoPreview(
    V2TimMessage message, String path) async {
  final preview = fileVideoPreview(message, path);
  if (preview == null) return null;
  final name = MediaMessageMetadata.fileName(preview.cloudCustomData, null);
  final named = await namedAttachmentCopy(path, name);
  preview.videoElem!.videoPath = named;
  preview.videoElem!.localVideoUrl = named;
  return preview;
}
