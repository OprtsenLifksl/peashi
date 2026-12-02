# Pea时

一款用 Flutter 写的工时记录 App，Material Design 3 风格，按日期记工时、算工资。

![License](https://img.shields.io/badge/license-GPL--3.0-green)

## 功能

- **日历记工时**：点日期记工时，支持白班 / 夜班 / 休息 / 请假 / 加班 / 调休，农历与法定节假日都标出来了
- **一键打卡**：首页打卡，不用填工时也算出勤
- **薪资计算**：底薪、加班费、补贴、扣款、试用期（试用底薪 / 转正日期）、自定义扣费项目，实发工资自动算
- **目标**：设立目标，波浪进度条
- **统计**：最近 6 个月每月工时，柱状图 / 折线图
- **数据管理**：导出 / 导入全部数据备份（含头像与设置），支持 WebDAV 备份与恢复
- **自定义**：界面颜色（白天 / 黑夜独立）、气泡颜色 / 大小 / 形状、格子描边、字体大小、底栏高度
- **本地优先**：数据只存在手机上，无广告，不联网也能用

## 构建

需要 Flutter 3.41+、JDK 17、Android SDK（NDK r27）。

```bash
flutter pub get
flutter build apk --release --target-platform android-arm64 --split-per-abi
```

产物在 `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`。

## 许可

本项目以 [GNU General Public License v3.0](LICENSE) 开源。

## 作者

由 [@OprtsenLifksl](https://github.com/OprtsenLifksl) 制作。
