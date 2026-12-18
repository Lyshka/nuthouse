<div align="center">

<img src="icon.svg" width="96" alt="Nuthouse">

# Nuthouse

*Атмосферная 2D point-and-click адвентюра*

![Godot](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-static%20typed-355570)
![Web](https://img.shields.io/badge/Web-Яндекс%20Игры-FC3F1D)
![Windows](https://img.shields.io/badge/Windows-Steam%20(позже)-1B2838?logo=steam&logoColor=white)
![Status](https://img.shields.io/badge/статус-в%20разработке-orange)

</div>

---

## Об игре

**Nuthouse** — 2D point-and-click адвентюра с упором на атмосферу, головоломки, инвентарь и диалоги.
Источники вдохновения: *Rusty Lake*, *Sally Face*, *Fran Bow*, *There Is No Game*.

> Сюжет и сеттинг пока в разработке.

## Особенности

- 🖱️ **Мышь, тач и геймпад одновременно**: устройство переключается на лету
- 🎮 **Виртуальный курсор для геймпада**, который примагничивается к активным объектам
- 🎒 **Инвентарь**, комбинирование предметов, головоломки
- 💬 **Диалоги** и переходы между комнатами
- 📱 **Работает на телефонах**: Web-версия для Яндекс Игр

## Управление

| Действие       | Мышь / тач      | Геймпад      |
|----------------|-----------------|--------------|
| Курсор         | движение / тап  | левый стик   |
| Взаимодействие | ЛКМ / тап       | **A**        |
| Назад / отмена | —               | **B**        |

## Технологии

- **Движок:** Godot 4.8, renderer Compatibility
- **Язык:** GDScript со статической типизацией
- **Разрешение:** 1920×1080, stretch `canvas_items`
- **Платформы:** Web (Яндекс Игры), затем Windows (Steam)

## Структура проекта

```
nuthouse/
├── scenes/    # комнаты, объекты, персонажи
├── scripts/   # логика и autoload-синглтоны
├── assets/    # графика, звук, шрифты
└── ui/        # инвентарь, диалоги, меню
```

## Запуск

1. Установите [Godot 4.8](https://godotengine.org/).
2. Склонируйте репозиторий:
   ```bash
   git clone https://github.com/Lyshka/nuthouse.git
   ```
3. Откройте `project.godot` в Godot и нажмите **F5**.

## Дорожная карта

- [ ] Каркас: курсор (мышь + тач + геймпад), InputMap
- [ ] Тестовая комната с кликабельными объектами
- [ ] Инвентарь
- [ ] Переходы между комнатами
- [ ] Диалоги
- [ ] Сохранения
- [ ] Web-сборка и Yandex Games SDK
- [ ] Windows-сборка для Steam

---

<div align="center"><sub>© Nuthouse. Все права защищены.</sub></div>
