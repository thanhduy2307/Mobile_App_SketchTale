import 'package:flutter/material.dart';
import '../../../models/child_daily_usage_log.dart';
import '../../../services/child_daily_usage_service.dart';
import '../../../state/app_state.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/app_config.dart';
import '../../../utils/responsive.dart';
import '../../../widgets/app_loading.dart';

/// Bottom sheet hiển thị chi tiết nhật ký sử dụng theo ngày & tra cứu ngày cụ thể
class DailyUsageHistorySheet extends StatefulWidget {
  final AppState appState;

  const DailyUsageHistorySheet({super.key, required this.appState});

  static Future<void> show(BuildContext context, AppState appState) {
    final isTablet = Responsive.isTabletOrDesktop(context);
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: isTablet ? 740 : double.infinity,
      ),
      builder: (_) => DailyUsageHistorySheet(appState: appState),
    );
  }

  @override
  State<DailyUsageHistorySheet> createState() => _DailyUsageHistorySheetState();
}

class _DailyUsageHistorySheetState extends State<DailyUsageHistorySheet> {
  ChildDailyUsageLog? _selectedDateLog;
  DateTime? _selectedDate;
  bool _isSearchingDate = false;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    setState(() => _isRefreshing = true);
    await Future.wait([
      widget.appState.syncTodayDailyUsageFromBackend(),
      widget.appState.syncDailyUsageSummaryFromBackend(),
    ]);
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  String _formatYyyyMmDd(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String _formatDisplayDate(String rawDate) {
    final parts = rawDate.split('-');
    if (parts.length == 3) {
      return '${parts[2]}/${parts[1]}/${parts[0]}';
    }
    return rawDate;
  }

  Future<void> _pickDateAndLookup() async {
    final childId = widget.appState.effectiveChildProfileId;
    if (childId == null || !AppConfig.isValidUuid(childId)) return;

    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _selectedDate = picked;
      _isSearchingDate = true;
    });

    final log = await ChildDailyUsageService.fetchUsageByDate(
      childId,
      _formatYyyyMmDd(picked),
      token: widget.appState.authToken,
    );

    if (mounted) {
      setState(() {
        _selectedDateLog = log;
        _isSearchingDate = false;
      });
    }
  }

  Widget _buildLogRow(ChildDailyUsageLog log, {bool highlight = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFFFFBEB) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlight
              ? const Color(0xFFFCD34D)
              : AppColors.outlineVariant.withValues(alpha: 0.35),
          width: highlight ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 16,
                    color: highlight
                        ? const Color(0xFFD97706)
                        : AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _formatDisplayDate(log.logDate),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: highlight
                          ? const Color(0xFF92400E)
                          : AppColors.onSurface,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  log.formattedDuration,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _miniChip(
                Icons.menu_book_rounded,
                'Truyện đã đọc: ${log.storyReadCount}',
                const Color(0xFF0284C7),
                const Color(0xFFF0F9FF),
              ),
              _miniChip(
                Icons.palette_rounded,
                'Nhân vật tạo: ${log.characterCreatedCount}',
                const Color(0xFF7C3AED),
                const Color(0xFFF5F3FF),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniChip(
    IconData icon,
    String text,
    Color textColor,
    Color bgColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: textColor),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = Responsive.isTabletOrDesktop(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    final summary = widget.appState.dailyUsageSummary;
    final logs = List<ChildDailyUsageLog>.from(summary?.dailyLogs ?? const [])
      ..sort((a, b) => b.logDate.compareTo(a.logDate));

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isTablet ? 740 : double.infinity,
          maxHeight: maxHeight,
        ),
        child: Container(
          width: isTablet ? 740 : double.infinity,
          margin: EdgeInsets.only(top: MediaQuery.sizeOf(context).height * 0.1),
          decoration: const BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(9999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFFFBEB),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.history_toggle_off_rounded,
                              color: Color(0xFFD97706),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Nhật Ký Hoạt Động Hằng Ngày',
                                  style: AppTypography.headlineSm(
                                    color: AppColors.onSurface,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'Theo dõi thời gian đọc truyện & sáng tạo của bé',
                                  style: AppTypography.labelSm(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isSearchingDate ? null : _pickDateAndLookup,
                        icon: const Icon(Icons.date_range_rounded, size: 18),
                        label: Text(
                          _selectedDate != null
                              ? 'Ngày đã chọn: ${_formatDisplayDate(_formatYyyyMmDd(_selectedDate!))}'
                              : 'Tra cứu theo ngày cụ thể',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF92400E),
                          side: const BorderSide(color: Color(0xFFFCD34D)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    if (_selectedDate != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _selectedDate = null;
                            _selectedDateLog = null;
                          });
                        },
                        icon: const Icon(Icons.clear_rounded),
                        tooltip: 'Xóa lọc ngày',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_isSearchingDate)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: AppLoadingLogo(size: 32)),
                        )
                      else if (_selectedDateLog != null) ...[
                        Text(
                          'Kết quả tra cứu ngày ${_formatDisplayDate(_selectedDateLog!.logDate)}',
                          style: AppTypography.labelMd(
                            color: const Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildLogRow(_selectedDateLog!, highlight: true),
                        const SizedBox(height: 12),
                      ],

                      if (summary != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F9FF),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFBAE6FD)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _summaryStat(
                                '${summary.totalActiveDays}',
                                'Ngày hoạt động',
                              ),
                              _summaryStat(
                                '${summary.averageDailyDurationMinutes.toStringAsFixed(1)}p',
                                'TB / ngày',
                              ),
                              _summaryStat(
                                '${summary.totalStoriesRead}',
                                'Lượt đọc',
                              ),
                              _summaryStat(
                                '${summary.totalCharactersCreated}',
                                'Nhân vật',
                              ),
                            ],
                          ),
                        ),

                      Text(
                        'Lịch sử gần đây (${logs.length} ngày)',
                        style: AppTypography.labelMd(
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (logs.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.outlineVariant.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          ),
                          child: Text(
                            'Chưa có dữ liệu lịch sử các ngày trước.',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySm(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        ...logs.map((log) => _buildLogRow(log)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryStat(String val, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          val,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0369A1),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0C4A6E),
          ),
        ),
      ],
    );
  }
}
