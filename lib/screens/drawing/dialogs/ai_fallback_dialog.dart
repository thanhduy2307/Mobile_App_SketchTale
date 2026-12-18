import 'package:flutter/material.dart';
import '../../../models/drawing_ai_models.dart';
import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../drawing_styles.dart';

/// Dialog Giai doan 1 Du phong: Khi AI chua nhan dien duoc ro net ve
/// Cho be chon cach 1 (Ve lai net ro hon) hoac cach 2 (Noi/Go y tuong + tu chon loai nhan vat).
class AiFallbackDialog extends StatefulWidget {
  final AnalyzeDrawingResponse analyzeData;
  final List<CharType> availableCharTypes;
  final void Function({
    required String drawingId,
    required String originalImageUrl,
    required String charTypeId,
    required String charTypeName,
    String? standardizedPrompt,
    String? childAdditionalIdea,
    List<String>? detectedTags,
    bool isRegenerate,
  }) onGenerate;
  final VoidCallback onRedraw;
  final void Function(String msg)? onShowToast;

  const AiFallbackDialog({
    super.key,
    required this.analyzeData,
    required this.availableCharTypes,
    required this.onGenerate,
    required this.onRedraw,
    this.onShowToast,
  });

  @override
  State<AiFallbackDialog> createState() => _AiFallbackDialogState();
}

class _AiFallbackDialogState extends State<AiFallbackDialog> {
  late final TextEditingController _ideaController;
  late String _selectedCharTypeId;
  late String _selectedCharTypeName;

  @override
  void initState() {
    super.initState();
    _ideaController = TextEditingController();
    _selectedCharTypeId = '';
    _selectedCharTypeName = '';
  }

  /// Trả về emoji tương ứng với từng loại nhân vật/động vật.
  /// Trả về `null` nếu không có icon thay thế phù hợp để bỏ qua khỏi danh sách gợi ý.
  String? _emojiForCharType(String name) {
    final lower = name.toLowerCase().trim();
    // Ưu tiên khớp từ ghép trước để tránh nhầm với từ đơn
    if (lower.contains('gấu trúc') || lower.contains('panda')) return '🐼';
    if (lower.contains('gấu mèo') || lower.contains('raccoon')) return '🦝';
    if (lower.contains('gấu bông') || lower.contains('teddy')) return '🧸';
    if (lower.contains('nàng tiên cá') || lower.contains('mermaid')) return '🧜‍♀️';
    if (lower.contains('cá mập') || lower.contains('shark')) return '🦈';
    if (lower.contains('cá voi') || lower.contains('whale')) return '🐳';
    if (lower.contains('cá heo') || lower.contains('dolphin')) return '🐬';
    if (lower.contains('cá sấu') || lower.contains('crocodile')) return '🐊';
    if (lower.contains('chim cánh cụt') || lower.contains('penguin')) return '🐧';
    if (lower.contains('chim hồng hạc') || lower.contains('flamingo')) return '🦩';
    if (lower.contains('chuột túi') || lower.contains('kangaroo')) return '🦘';
    if (lower.contains('ngựa vằn') || lower.contains('zebra')) return '🦓';
    if (lower.contains('hươu cao cổ') || lower.contains('giraffe')) return '🦒';
    if (lower.contains('rùa biển') || lower.contains('sea turtle') || lower.contains('rùa') || lower.contains('turtle')) {
      return '🐢';
    }
    if (lower.contains('khủng long') || lower.contains('dino')) return '🦕';
    if (lower.contains('sư tử') || lower.contains('lion')) return '🦁';
    if (lower.contains('tê giác') || lower.contains('rhinoceros')) return '🦏';
    if (lower.contains('bạch tuộc') || lower.contains('octopus')) return '🐙';
    if (lower.contains('tôm hùm') || lower.contains('lobster')) return '🦞';
    if (lower.contains('thiên nga') || lower.contains('swan')) return '🦢';
    if (lower.contains('bọ cạp') || lower.contains('scorpion')) return '🦂';
    if (lower.contains('ốc sên') || lower.contains('snail')) return '🐌';
    if (lower.contains('lạc đà') || lower.contains('camel')) return '🐪';
    if (lower.contains('thiên thần') || lower.contains('angel')) return '👼';
    if (lower.contains('người tuyết') || lower.contains('snowman')) return '⛄';
    if (lower.contains('công chúa') || lower.contains('princess')) return '👸';
    if (lower.contains('siêu nhân') || lower.contains('hero')) return '🦸';
    if (lower.contains('robot')) return '🤖';
    if (lower.contains('kỳ lân') || lower.contains('unicorn')) return '🦄';

    // Động vật & nhân vật từ đơn
    if (lower.contains('mèo') || lower.contains('cat')) return '🐱';
    if (lower.contains('chó') || lower.contains('cún') || lower.contains('dog')) {
      return '🐶';
    }
    if (lower.contains('thỏ') || lower.contains('rabbit') || lower.contains('bunny')) {
      return '🐰';
    }
    if (lower.contains('gấu') || lower.contains('bear')) return '🐻';
    if (lower.contains('rồng') || lower.contains('dragon')) return '🐉';
    if (lower.contains('hổ') || lower.contains('tiger')) return '🐯';
    if (lower == 'cá' || lower.contains('con cá') || lower.contains('fish')) return '🐟';
    if (lower.contains('vẹt') || lower.contains('parrot')) return '🦜';
    if (lower.contains('vịt') || lower.contains('duck')) return '🦆';
    if (lower == 'cú' || lower.contains('chim cú') || lower.contains('owl')) return '🦉';
    if (lower.contains('chim') || lower.contains('bird')) return '🐦';
    if (lower.contains('voi') || lower.contains('elephant')) return '🐘';
    if (lower.contains('khỉ') || lower.contains('monkey')) return '🐵';
    if (lower.contains('bướm') || lower.contains('butterfly')) return '🦋';
    if (lower == 'ong' || lower.contains('con ong') || lower.contains('bee')) return '🐝';
    if (lower.contains('kiến') || lower.contains('ant')) return '🐜';
    if (lower.contains('dơi') || lower.contains('bat')) return '🦇';
    if (lower.contains('nhện') || lower.contains('spider')) return '🕷️';
    if (lower.contains('muỗi') || lower.contains('mosquito')) return '🦟';
    if (lower == 'bò' || lower.contains('con bò') || lower.contains('cow')) return '🐮';
    if (lower.contains('lợn') || lower.contains('heo') || lower.contains('pig')) return '🐷';
    if (lower.contains('cừu') || lower.contains('sheep')) return '🐑';
    if (lower == 'dê' || lower.contains('con dê') || lower.contains('goat')) return '🐐';
    if (lower.contains('ngựa') || lower.contains('horse')) return '🐴';
    if (lower.contains('cua') || lower.contains('crab')) return '🦀';
    if (lower.contains('ếch') || lower.contains('frog')) return '🐸';
    if (lower.contains('nhím') || lower.contains('hedgehog')) return '🦔';
    if (lower.contains('chuột') || lower.contains('mouse')) return '🐭';
    if (lower.contains('rắn') || lower.contains('snake')) return '🐍';
    if (lower.contains('sóc') || lower.contains('squirrel')) return '🐿️';
    if (lower.contains('cáo') || lower.contains('fox')) return '🦊';
    if (lower.contains('sói') || lower.contains('wolf')) return '🐺';

    // Phương tiện / thiên nhiên có icon rõ ràng
    if (lower.contains('máy bay') || lower.contains('airplane')) return '✈️';
    if (lower.contains('xe buýt') || lower.contains('bus')) return '🚌';
    if (lower.contains('xe tải') || lower.contains('truck')) return '🚚';
    if (lower.contains('ô tô') || lower.contains('car')) return '🚗';
    if (lower.contains('tàu hỏa') || lower.contains('train')) return '🚂';
    if (lower.contains('thuyền buồm') || lower.contains('sailboat')) return '⛵';
    if (lower.contains('lâu đài') || lower.contains('castle')) return '🏰';
    if (lower.contains('cầu vồng') || lower.contains('rainbow')) return '🌈';
    if (lower.contains('mặt trời') || lower.contains('sun')) return '☀️';
    if (lower.contains('mặt trăng') || lower.contains('moon')) return '🌙';
    if (lower.contains('ngôi sao') || lower.contains('star')) return '⭐';
    if (lower.contains('bông tuyết') || lower.contains('snowflake')) return '❄️';
    if (lower.contains('xương rồng') || lower.contains('cactus')) return '🌵';
    if (lower.contains('cây') || lower.contains('tree')) return '🌳';
    if (lower.contains('nấm') || lower.contains('mushroom')) return '🍄';
    if (lower == 'hoa' || lower == 'bông hoa' || lower.contains('flower')) return '🌸';
    if (lower.contains('cà rốt') || lower.contains('carrot')) return '🥕';
    if (lower.contains('dâu tây') || lower.contains('strawberry')) return '🍓';
    if (lower.contains('dưa hấu') || lower.contains('watermelon')) return '🍉';
    if (lower.contains('dứa') || lower.contains('pineapple')) return '🍍';
    if (lower.contains('quả lê') || lower.contains('pear')) return '🍐';
    if (lower.contains('khoai tây') || lower.contains('potato')) return '🥔';
    if (lower.contains('hành tây') || lower.contains('onion')) return '🧅';
    if (lower.contains('đậu phộng') || lower.contains('peanut')) return '🥜';
    if (lower.contains('nến') || lower.contains('candle')) return '🕯️';
    if (lower.contains('bút chì') || lower.contains('pencil')) return '✏️';
    if (lower == 'ô' || lower == 'cái ô' || lower.contains('umbrella')) return '☂️';

    return null;
  }

  @override
  void dispose() {
    _ideaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          width: 520,
          padding: DrawingStyles.dialogPadding,
          decoration: DrawingStyles.dialogCardDecoration,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Fallback Title Badge & Close Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 32),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: DrawingStyles.pendingBadgeDecoration,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.help_outline_rounded,
                          color: Color(0xFFB45309),
                          size: 18,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Mèo Miu Chưa Nhìn Rõ Nét Vẽ Này Rùi',
                          style: DrawingStyles.pendingBadgeText,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 22, color: Colors.black),
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    tooltip: 'Đóng',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Bé ơi đừng lo nhé! Bé hãy chọn 1 trong 2 cách dưới đây nha:',
                style: AppTypography.bodySm(
                  color: AppColors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // Cách 1: Vẽ lại nét rõ hơn
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.outlineVariant,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.palette_rounded, size: 24, color: AppColors.primaryDark),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cách 1: Vẽ lại nét rõ hơn',
                            style: AppTypography.labelMd(
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            'Tẩy bớt nét thừa hoặc vẽ thêm mắt mũi',
                            style: AppTypography.bodySm(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onRedraw();
                      },
                      style: DrawingStyles.outlineRoundedBtn,
                      child: const Text(
                        'Vẽ Lại',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Cách 2: Nhập ý tưởng và tự chọn loại nhân vật
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primaryContainer,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.edit_note_rounded,
                          size: 22,
                          color: AppColors.primaryDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Cách 2: Ghi ý tưởng của bé',
                            style: AppTypography.labelMd(
                              color: AppColors.primaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _ideaController,
                      minLines: 2,
                      maxLines: 3,
                      style: AppTypography.bodyMd(
                        color: AppColors.onSurface,
                      ).copyWith(fontSize: 14.5, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        hintText: 'Ví dụ: Khủng long màu xanh biết bay, mặc áo choàng đỏ...',
                        hintStyle: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF475569),
                          fontWeight: FontWeight.w500,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.all(12),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFF94A3B8),
                            width: 1.4,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFD97706),
                            width: 2.0,
                          ),
                        ),
                      ),
                    ),
                    Builder(
                      builder: (context) {
                        final iconItems = <({CharType ct, String emoji})>[];
                        for (final ct in widget.availableCharTypes) {
                          final emoji = _emojiForCharType(ct.name);
                          if (emoji != null) {
                            iconItems.add((ct: ct, emoji: emoji));
                          }
                        }
                        if (iconItems.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 10),
                            Text(
                              'Chọn bạn nhỏ (có thể bỏ qua):',
                              style: AppTypography.labelSm(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              child: Row(
                                children: iconItems.map((entry) {
                                  final ct = entry.ct;
                                  final emoji = entry.emoji;
                                  final isSel = (ct.id == _selectedCharTypeId);
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          if (isSel) {
                                            _selectedCharTypeId = '';
                                            _selectedCharTypeName = '';
                                          } else {
                                            _selectedCharTypeId = ct.id;
                                            _selectedCharTypeName = ct.name;
                                          }
                                        });
                                      },
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 160),
                                        width: 76,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSel
                                              ? const Color(0xFFFEF3C7)
                                              : Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: isSel
                                                ? const Color(0xFFF59E0B)
                                                : AppColors.outlineVariant,
                                            width: isSel ? 2.0 : 1.0,
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              emoji,
                                              style:
                                                  const TextStyle(fontSize: 26),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              ct.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: isSel
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                                color: isSel
                                                    ? const Color(0xFF92400E)
                                                    : AppColors
                                                        .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Button to generate with child's idea
              FilledButton(
                onPressed: () {
                  final idea = _ideaController.text.trim();
                  if (_selectedCharTypeId.isEmpty && idea.isEmpty) {
                    widget.onShowToast?.call(
                      'Bé hãy ghi ý tưởng hoặc chọn một bạn nhỏ trước khi tạo nhé!',
                    );
                    return;
                  }
                  Navigator.of(context).pop();
                  // Khi vào Fallback (AI chưa nhận rõ hoặc bị lọc "nét vẽ nguệch ngoạc"):
                  // KHÔNG truyền standardizedPrompt/detectedTags cũ của nét vẽ lỗi,
                  // và nếu bé chỉ chọn icon loài (không gõ text) thì truyền kèm ý tưởng theo loài đã chọn
                  // để BE đi vào Nhánh 2.2 lấy loài bé chọn làm trung tâm thay vì vẽ lại nét nguệch ngoạc cũ.
                  final effectiveIdea = idea.isNotEmpty
                      ? idea
                      : (_selectedCharTypeName.isNotEmpty
                            ? 'Một bạn $_selectedCharTypeName đáng yêu theo phong cách truyện tranh thiếu nhi'
                            : null);
                  widget.onGenerate(
                    drawingId: widget.analyzeData.drawingId,
                    originalImageUrl: widget.analyzeData.originalImageUrl,
                    charTypeId: _selectedCharTypeId,
                    charTypeName: _selectedCharTypeName,
                    standardizedPrompt: null,
                    childAdditionalIdea: effectiveIdea,
                    detectedTags: null,
                    isRegenerate: false,
                  );
                },
                style: DrawingStyles.primaryRoundedBtn,
                child: const Text(
                  'Tạo Nhân Vật Với Ý Tưởng Này',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
        ),
    );
  }
}

