import pandas as pd
import matplotlib.pyplot as plt
import numpy as np
from sqlalchemy import create_engine
import os
import seaborn as sns

# =============================================
# НАСТРОЙКА
# =============================================
os.makedirs('graphs', exist_ok=True)

# КРАСИВЫЙ СТИЛЬ
plt.style.use('seaborn-v0_8-darkgrid')
sns.set_palette("Set2")
plt.rcParams['figure.figsize'] = (12, 6)
plt.rcParams['font.size'] = 12
plt.rcParams['axes.titlesize'] = 14
plt.rcParams['axes.titleweight'] = 'bold'

# =============================================
# ПОДКЛЮЧЕНИЕ К БД
# =============================================
engine = create_engine("postgresql://postgres:test1234@localhost:5432/transfer_market")

print("\n" + "="*60)
print("ЗАГРУЗКА ДАННЫХ ИЗ PgAdmin")
print("="*60)

df_players = pd.read_sql("SELECT * FROM players", engine)
df_transfers = pd.read_sql("SELECT * FROM transfers", engine)
df_clubs = pd.read_sql("SELECT * FROM clubs", engine)

print(f"✅ Загружено игроков: {len(df_players)}")
print(f"✅ Загружено трансферов: {len(df_transfers)}")
print(f"✅ Загружено клубов: {len(df_clubs)}")

# =============================================
# ОЧИСТКА
# =============================================
df_players = df_players.drop_duplicates()
df_players = df_players.dropna(subset=['age', 'market_value_euro', 'goals'])

# Убираем выбросы (игроки с аномально высокой ценой)
q99 = df_players['market_value_euro'].quantile(0.99)
df_players_clean = df_players[df_players['market_value_euro'] <= q99]

print(f"✅ После очистки: {len(df_players_clean)} игроков")

# =============================================
# АНАЛИТИКА КОРРЕЛЯЦИЙ (ГЛАВНОЕ ДЛЯ ТЕМЫ!)
# =============================================
print("\n" + "="*60)
print("📊 АНАЛИЗ ЗАВИСИМОСТЕЙ (тема работы)")
print("="*60)

# 1. Корреляция возраста и стоимости
age_corr = df_players_clean['age'].corr(df_players_clean['market_value_euro'])
print(f"\n1. КОРРЕЛЯЦИЯ: Возраст ↔ Стоимость = {age_corr:.3f}")
if age_corr < 0:
    print(f"   → Вывод: Чем старше игрок, тем дешевле (коэффициент {abs(age_corr):.2f})")

# 2. Корреляция голов и стоимости
goals_corr = df_players_clean['goals'].corr(df_players_clean['market_value_euro'])
print(f"\n2. КОРРЕЛЯЦИЯ: Голы ↔ Стоимость = {goals_corr:.3f}")
if goals_corr > 0:
    print(f"   → Вывод: Чем больше голов, тем дороже (сила связи {goals_corr:.2f})")

# 3. Корреляция ассистов и стоимости
assists_corr = df_players_clean['assists'].corr(df_players_clean['market_value_euro'])
print(f"\n3. КОРРЕЛЯЦИЯ: Ассисты ↔ Стоимость = {assists_corr:.3f}")

# 4. Корреляция результативных действий (голы+ассисты) и стоимости
df_players_clean['contributions'] = df_players_clean['goals'] + df_players_clean['assists']
contrib_corr = df_players_clean['contributions'].corr(df_players_clean['market_value_euro'])
print(f"\n4. КОРРЕЛЯЦИЯ: G+A ↔ Стоимость = {contrib_corr:.3f}")
print(f"   → ГЛАВНЫЙ ВЫВОД: Результативные действия объясняют {contrib_corr**2*100:.1f}% стоимости игрока")

# 5. Сравнение позиций
print("\n5. СРЕДНЯЯ СТОИМОСТЬ ПО ПОЗИЦИЯМ:")
position_avg = df_players_clean.groupby('position')['market_value_euro'].mean().sort_values(ascending=False)
for pos, val in position_avg.items():
    print(f"   {pos}: {val/1e6:.2f} млн €")

# =============================================
# ГРАФИК 1: LINE CHART (Стоимость vs Возраст сглажено)
# =============================================
fig1, ax1 = plt.subplots(figsize=(12, 6))

age_grouped = df_players_clean.groupby('age')['market_value_euro'].mean()
age_smooth = age_grouped.rolling(window=3, center=True, min_periods=1).mean()

ax1.plot(age_grouped.index, age_grouped.values/1e6, 'o-', alpha=0.5, markersize=4, label='Средняя')
ax1.plot(age_smooth.index, age_smooth.values/1e6, 'r-', linewidth=3, label='Сглаженная')
ax1.axvline(x=26, color='green', linestyle='--', alpha=0.7, label='Пик карьеры (26 лет)')

ax1.set_xlabel('Возраст игрока', fontsize=12)
ax1.set_ylabel('Стоимость (млн €)', fontsize=12)
ax1.set_title('Зависимость рыночной стоимости от возраста', fontsize=14, fontweight='bold')
ax1.legend()
ax1.grid(True, alpha=0.3)

plt.tight_layout()
plt.savefig('graphs/1_line_chart.png', dpi=150, bbox_inches='tight')
print("\n✅ График 1 сохранен: graphs/1_line_chart.png")

# =============================================
# ГРАФИК 2: BAR CHART (Сравнение позиций)
# =============================================
fig2, ax2 = plt.subplots(figsize=(10, 6))

position_stats = df_players_clean.groupby('position').agg({
    'market_value_euro': 'mean',
    'goals': 'mean',
    'assists': 'mean'
}).round(2)

position_stats['value_meur'] = position_stats['market_value_euro'] / 1e6
colors = ['#ff6b6b', '#4ecdc4', '#45b7d1', '#96ceb4']
bars = ax2.bar(position_stats.index, position_stats['value_meur'], color=colors, edgecolor='black', linewidth=1.5)

# Добавляем значения на столбцы
for bar, val in zip(bars, position_stats['value_meur']):
    ax2.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 0.5, 
             f'{val:.1f}', ha='center', va='bottom', fontweight='bold')

ax2.set_xlabel('Позиция', fontsize=12)
ax2.set_ylabel('Средняя стоимость (млн €)', fontsize=12)
ax2.set_title('Сравнение рыночной стоимости по позициям', fontsize=14, fontweight='bold')
ax2.grid(axis='y', alpha=0.3)

plt.tight_layout()
plt.savefig('graphs/2_bar_chart.png', dpi=150, bbox_inches='tight')
print("✅ График 2 сохранен: graphs/2_bar_chart.png")

# =============================================
# ГРАФИК 3: PIE CHART (Распределение позиций)
# =============================================
fig3, ax3 = plt.subplots(figsize=(8, 8))

position_counts = df_players_clean['position'].value_counts()
colors = ['#ff9999', '#66b3ff', '#99ff99', '#ffcc99']
explode = (0.05, 0, 0, 0)

wedges, texts, autotexts = ax3.pie(position_counts, 
                                     labels=position_counts.index,
                                     autopct='%1.1f%%',
                                     colors=colors,
                                     explode=explode,
                                     shadow=True,
                                     startangle=90)
ax3.set_title('Распределение игроков по позициям', fontsize=14, fontweight='bold')

plt.tight_layout()
plt.savefig('graphs/3_pie_chart.png', dpi=150, bbox_inches='tight')
print("✅ График 3 сохранен: graphs/3_pie_chart.png")

# =============================================
# ГРАФИК 4: SCATTER (ГОЛЫ + АССИСТЫ vs СТОИМОСТЬ)
# =============================================
fig4, ax4 = plt.subplots(figsize=(12, 8))

# Создаем колонку "результативные действия"
df_players_clean['G+A'] = df_players_clean['goals'] + df_players_clean['assists']

# Цвета для разных позиций
position_colors = {'Forward': 'red', 'Midfielder': 'blue', 'Defender': 'green', 'Goalkeeper': 'orange'}

for position, color in position_colors.items():
    subset = df_players_clean[df_players_clean['position'] == position]
    ax4.scatter(subset['G+A'], subset['market_value_euro']/1e6, 
                c=color, label=position, alpha=0.6, s=40)

# Линия тренда
x_all = df_players_clean['G+A']
y_all = df_players_clean['market_value_euro']/1e6
z = np.polyfit(x_all, y_all, 1)
p = np.poly1d(z)

# Считаем R²
from sklearn.metrics import r2_score
r2 = r2_score(y_all, p(x_all))

ax4.plot(sorted(x_all), p(sorted(x_all)), 'k--', linewidth=2, 
         label=f'Тренд (R² = {r2:.3f})')

ax4.set_xlabel('Результативные действия (Голы + Ассисты)', fontsize=12)
ax4.set_ylabel('Рыночная стоимость (млн €)', fontsize=12)
ax4.set_title('Зависимость стоимости от результативных действий (G+A)', 
              fontsize=14, fontweight='bold')
ax4.legend()
ax4.grid(True, alpha=0.3)

# Добавляем подпись с выводом
if r2 > 0.3:
    ax4.text(0.05, 0.95, f'✓ Связь обнаружена!\nR² = {r2:.3f}', 
             transform=ax4.transAxes, fontsize=12,
             bbox=dict(boxstyle="round,pad=0.3", facecolor="lightgreen"))

plt.tight_layout()
plt.savefig('graphs/4_scatter_improved.png', dpi=150, bbox_inches='tight')
print("✅ График 4: graphs/4_scatter_improved.png")

# =============================================
# ГРАФИК 5: BOXPLOT (Разброс стоимости по позициям)
# =============================================
fig5, ax5 = plt.subplots(figsize=(10, 8))

# Готовим данные для boxplot
data_to_plot = []
positions_order = ['Forward', 'Midfielder', 'Defender', 'Goalkeeper']
colors_box = ['#ff6b6b', '#4ecdc4', '#45b7d1', '#96ceb4']

for pos in positions_order:
    values = df_players_clean[df_players_clean['position'] == pos]['market_value_euro'] / 1e6
    data_to_plot.append(values)

# Рисуем boxplot
bp = ax5.boxplot(data_to_plot, labels=positions_order, patch_artist=True, widths=0.6)

# Красим коробочки
for patch, color in zip(bp['boxes'], colors_box):
    patch.set_facecolor(color)
    patch.set_alpha(0.7)

# Добавляем средние значения
means = df_players_clean.groupby('position')['market_value_euro'].mean() / 1e6
for i, pos in enumerate(positions_order):
    ax5.scatter(i+1, means[pos], color='red', s=100, zorder=3, 
                marker='D', edgecolor='black', label='Среднее' if i == 0 else '')
    ax5.annotate(f'{means[pos]:.1f}', (i+1, means[pos]), 
                 textcoords="offset points", xytext=(0,10), ha='center', fontweight='bold')

ax5.set_xlabel('Позиция', fontsize=12)
ax5.set_ylabel('Рыночная стоимость (млн €)', fontsize=12)
ax5.set_title('Распределение стоимости по позициям (Boxplot)', fontsize=14, fontweight='bold')
ax5.grid(axis='y', alpha=0.3)

# Добавляем легенду для среднего
ax5.scatter([], [], color='red', s=100, marker='D', edgecolor='black', label='Среднее значение')
ax5.legend(loc='upper right')

plt.tight_layout()
plt.savefig('graphs/5_boxplot.png', dpi=150, bbox_inches='tight')
print("✅ График 5: graphs/5_boxplot.png")