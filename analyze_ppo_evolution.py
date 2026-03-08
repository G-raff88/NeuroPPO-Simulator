#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
NeuroPPO Simulator - Analysis Script
Сравнительный анализ нейроэволюции и PPO в 6 мирах
"""

import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
import glob
import os
from pathlib import Path
import re

# Настройка стиля графиков
plt.style.use('seaborn-v0_8-darkgrid')
sns.set_palette("husl")
plt.rcParams['figure.figsize'] = [15, 10]
plt.rcParams['font.size'] = 12
plt.rcParams['axes.titlesize'] = 14
plt.rcParams['axes.labelsize'] = 12

class NeuroPPOAnalyzer:
    def __init__(self, data_dir='.'):
        self.data_dir = data_dir
        self.data = {}
        self.summary = {}
        self.load_data()
        
    def load_data(self):
        """Загрузка всех CSV файлов"""
        files = glob.glob(os.path.join(self.data_dir, "stats_*.csv"))
        print(f"Найдено файлов: {len(files)}")
        
        for file in sorted(files):
            try:
                df = pd.read_csv(file)
                if len(df) == 0:
                    continue
                    
                # Извлекаем ID и метод из имени файла
                filename = Path(file).stem
                match = re.search(r'stats_(\d+)_(\w+)', filename)
                if match:
                    world_id = int(match.group(1))
                    method = match.group(2)
                    
                    # Определяем условие по конфигурации
                    condition = df['condition'].iloc[0] if 'condition' in df.columns else 'unknown'
                    
                    key = f"{world_id:02d}_{method}_{condition}"
                    self.data[key] = df
                    print(f"  Загружен: {key} ({len(df)} записей)")
                    
            except Exception as e:
                print(f"Ошибка загрузки {file}: {e}")
        
        print(f"Всего загружено миров: {len(self.data)}")
        
    def calculate_summary(self):
        """Расчёт сводной статистики для каждого мира"""
        for key, df in self.data.items():
            if len(df) == 0:
                continue
                
            last_row = df.iloc[-1]
            
            # Основные метрики
            summary = {
                'method': df['method'].iloc[0] if 'method' in df.columns else 'unknown',
                'condition': df['condition'].iloc[0] if 'condition' in df.columns else 'unknown',
                'duration': df['time'].iloc[-1] if 'time' in df.columns else 0,
                'max_energy': df['avg_energy'].max() if 'avg_energy' in df.columns else 0,
                'final_energy': df['avg_energy'].iloc[-1] if 'avg_energy' in df.columns else 0,
                'total_collected': df['total_collected'].iloc[-1] if 'total_collected' in df.columns else 0,
                'collected_rate': df['collected_rate'].mean() if 'collected_rate' in df.columns else 0,
                'avg_survival': df['survival_rate'].mean() if 'survival_rate' in df.columns else 0,
                'final_survival': df['survival_rate'].iloc[-1] if 'survival_rate' in df.columns else 0,
                'exploration': df['exploration_cells'].iloc[-1] if 'exploration_cells' in df.columns else 0,
                'energy_variance': df['energy_variance'].mean() if 'energy_variance' in df.columns else 0,
                'collisions': df['total_collisions'].iloc[-1] if 'total_collisions' in df.columns else 0,
            }
            
            # Эффективность (собранные ресурсы на агента)
            if 'population' in df.columns:
                pop = df['population'].iloc[0]
                summary['efficiency'] = summary['total_collected'] / pop if pop > 0 else 0
            
            self.summary[key] = summary
    
    def plot_energy_over_time(self, save=True):
        """График средней энергии по времени"""
        fig, axes = plt.subplots(2, 3, figsize=(18, 10))
        axes = axes.flatten()
        
        for idx, (key, df) in enumerate(sorted(self.data.items())):
            if idx >= 6:
                break
                
            ax = axes[idx]
            if 'time' in df.columns and 'avg_energy' in df.columns:
                ax.plot(df['time'], df['avg_energy'], linewidth=2, label=key)
                ax.fill_between(df['time'], 
                               df['min_energy'] if 'min_energy' in df.columns else df['avg_energy']*0.8,
                               df['max_energy'] if 'max_energy' in df.columns else df['avg_energy']*1.2,
                               alpha=0.2)
                
                # Отметка динамической фазы
                if 'dynamic_phase' in df.columns:
                    for phase in [0, 1, 2]:
                        phase_data = df[df['dynamic_phase'] == phase]
                        if len(phase_data) > 0:
                            ax.axvspan(phase_data['time'].min(), phase_data['time'].max(), 
                                     alpha=0.1, color=['green', 'yellow', 'red'][phase])
                
                ax.set_xlabel('Время (с)')
                ax.set_ylabel('Средняя энергия')
                ax.set_title(f'Мир {key}')
                ax.grid(True, alpha=0.3)
                ax.legend()
        
        plt.suptitle('Средняя энергия агентов по времени', fontsize=16, y=1.02)
        plt.tight_layout()
        if save:
            plt.savefig('analysis_energy_over_time.png', dpi=150, bbox_inches='tight')
        plt.show()
    
    def plot_collected_resources(self, save=True):
        """График собранных ресурсов"""
        fig, axes = plt.subplots(2, 3, figsize=(18, 10))
        axes = axes.flatten()
        
        for idx, (key, df) in enumerate(sorted(self.data.items())):
            if idx >= 6:
                break
                
            ax = axes[idx]
            if 'time' in df.columns and 'total_collected' in df.columns:
                ax.plot(df['time'], df['total_collected'], linewidth=2, label=key)
                
                # Скорость сбора
                if 'collected_rate' in df.columns:
                    ax2 = ax.twinx()
                    ax2.plot(df['time'], df['collected_rate'], '--', alpha=0.5, color='orange')
                    ax2.set_ylabel('Скорость сбора (рес/с)', color='orange')
                    ax2.tick_params(axis='y', labelcolor='orange')
                
                ax.set_xlabel('Время (с)')
                ax.set_ylabel('Всего собрано ресурсов')
                ax.set_title(f'Мир {key}')
                ax.grid(True, alpha=0.3)
        
        plt.suptitle('Собранные ресурсы по времени', fontsize=16, y=1.02)
        plt.tight_layout()
        if save:
            plt.savefig('analysis_collected_resources.png', dpi=150, bbox_inches='tight')
        plt.show()
    
    def plot_survival_rate(self, save=True):
        """График выживаемости"""
        fig, axes = plt.subplots(2, 3, figsize=(18, 10))
        axes = axes.flatten()
        
        for idx, (key, df) in enumerate(sorted(self.data.items())):
            if idx >= 6:
                break
                
            ax = axes[idx]
            if 'time' in df.columns and 'survival_rate' in df.columns:
                ax.plot(df['time'], df['survival_rate'] * 100, linewidth=2, color='green')
                ax.set_xlabel('Время (с)')
                ax.set_ylabel('Выживаемость (%)')
                ax.set_title(f'Мир {key}')
                ax.set_ylim([0, 105])
                ax.grid(True, alpha=0.3)
        
        plt.suptitle('Выживаемость агентов по времени', fontsize=16, y=1.02)
        plt.tight_layout()
        if save:
            plt.savefig('analysis_survival_rate.png', dpi=150, bbox_inches='tight')
        plt.show()
    
    def plot_comparison_bars(self, save=True):
        """Сравнительная гистограмма для всех миров"""
        self.calculate_summary()
        
        if not self.summary:
            print("Нет данных для сводной статистики")
            return
        
        # Подготовка данных
        df_summary = pd.DataFrame(self.summary).T
        
        # Группировка по методу и условию
        metrics = ['final_energy', 'total_collected', 'avg_survival', 'exploration']
        titles = ['Финальная энергия', 'Всего собрано', 'Средняя выживаемость', 'Исследовано клеток']
        
        fig, axes = plt.subplots(2, 2, figsize=(16, 12))
        axes = axes.flatten()
        
        for idx, (metric, title) in enumerate(zip(metrics, titles)):
            ax = axes[idx]
            
            # Группировка
            evo_data = df_summary[df_summary['method'] == 'evolution'][metric]
            ppo_data = df_summary[df_summary['method'] == 'ppo'][metric]
            
            conditions = ['NORMAL', 'LOW', 'DYNAMIC']
            x = np.arange(len(conditions))
            width = 0.35
            
            evo_values = []
            ppo_values = []
            
            for cond in conditions:
                evo_values.append(df_summary[(df_summary['method'] == 'evolution') & 
                                           (df_summary['condition'] == cond)][metric].mean())
                ppo_values.append(df_summary[(df_summary['method'] == 'ppo') & 
                                          (df_summary['condition'] == cond)][metric].mean())
            
            bars1 = ax.bar(x - width/2, evo_values, width, label='Evolution', alpha=0.8)
            bars2 = ax.bar(x + width/2, ppo_values, width, label='PPO', alpha=0.8)
            
            ax.set_xlabel('Условия')
            ax.set_ylabel(title)
            ax.set_title(f'{title} по условиям')
            ax.set_xticks(x)
            ax.set_xticklabels(conditions)
            ax.legend()
            ax.grid(True, alpha=0.3, axis='y')
            
            # Добавление значений на столбцы
            for bars in [bars1, bars2]:
                for bar in bars:
                    height = bar.get_height()
                    ax.text(bar.get_x() + bar.get_width()/2., height,
                           f'{height:.1f}', ha='center', va='bottom', fontsize=9)
        
        plt.suptitle('Сравнение эффективности Evolution vs PPO', fontsize=16, y=1.02)
        plt.tight_layout()
        if save:
            plt.savefig('analysis_comparison_bars.png', dpi=150, bbox_inches='tight')
        plt.show()
    
    def plot_heatmap_correlation(self, save=True):
        """Тепловая карта корреляций"""
        self.calculate_summary()
        
        if not self.summary:
            return
        
        df_summary = pd.DataFrame(self.summary).T
        
        # Выбираем только числовые колонки
        numeric_cols = df_summary.select_dtypes(include=[np.number]).columns
        df_numeric = df_summary[numeric_cols]
        
        if len(df_numeric.columns) < 2:
            print("Недостаточно числовых данных для корреляции")
            return
        
        # Матрица корреляций
        corr = df_numeric.corr()
        
        fig, ax = plt.subplots(figsize=(12, 10))
        sns.heatmap(corr, annot=True, fmt='.2f', cmap='coolwarm', center=0,
                   square=True, linewidths=1, cbar_kws={"shrink": 0.8})
        
        ax.set_title('Корреляция между метриками', fontsize=16, pad=20)
        plt.tight_layout()
        if save:
            plt.savefig('analysis_correlation_heatmap.png', dpi=150, bbox_inches='tight')
        plt.show()
    
    def plot_dynamic_phase_analysis(self, save=True):
        """Анализ фаз для динамических миров"""
        fig, axes = plt.subplots(1, 2, figsize=(16, 6))
        
        for idx, method in enumerate(['evolution', 'ppo']):
            ax = axes[idx]
            
            # Находим динамические миры для данного метода
            for key, df in self.data.items():
                if 'dynamic_phase' not in df.columns:
                    continue
                    
                if df['method'].iloc[0] == method and df['condition'].iloc[0] == 'DYNAMIC':
                    # Группировка по фазам
                    phases = []
                    for phase in [0, 1, 2]:
                        phase_data = df[df['dynamic_phase'] == phase]
                        if len(phase_data) > 0:
                            phases.append({
                                'phase': ['Normal', 'Reducing', 'Low'][phase],
                                'avg_energy': phase_data['avg_energy'].mean(),
                                'survival': phase_data['survival_rate'].mean() * 100,
                                'collected': phase_data['collected_rate'].mean()
                            })
                    
                    if phases:
                        phase_df = pd.DataFrame(phases)
                        x = range(len(phase_df))
                        
                        ax.plot(x, phase_df['avg_energy'], 'o-', linewidth=2, label='Energy', color='blue')
                        ax.plot(x, phase_df['survival'], 's-', linewidth=2, label='Survival %', color='green')
                        ax.set_xticks(x)
                        ax.set_xticklabels(phase_df['phase'])
                        ax.set_xlabel('Фаза')
                        ax.set_ylabel('Значение')
                        ax.set_title(f'{method.upper()} - Динамика по фазам')
                        ax.legend()
                        ax.grid(True, alpha=0.3)
        
        plt.suptitle('Анализ фаз динамического дефицита', fontsize=16, y=1.02)
        plt.tight_layout()
        if save:
            plt.savefig('analysis_dynamic_phases.png', dpi=150, bbox_inches='tight')
        plt.show()
    
    def generate_report(self):
        """Генерация текстового отчёта"""
        self.calculate_summary()
        
        if not self.summary:
            print("Нет данных для отчёта")
            return
        
        df_summary = pd.DataFrame(self.summary).T
        
        # Сохраняем сводку в CSV
        df_summary.to_csv('analysis_summary.csv')
        print("\n" + "="*60)
        print("СВОДНЫЙ ОТЧЁТ ПО ВСЕМ МИРАМ")
        print("="*60)
        
        # Группировка по методу и условию
        for condition in ['NORMAL', 'LOW', 'DYNAMIC']:
            print(f"\n--- УСЛОВИЕ: {condition} ---")
            
            for method in ['evolution', 'ppo']:
                subset = df_summary[(df_summary['method'] == method) & 
                                   (df_summary['condition'] == condition)]
                
                if len(subset) > 0:
                    print(f"\n{method.upper()}:")
                    print(f"  Финальная энергия: {subset['final_energy'].mean():.1f}")
                    print(f"  Всего собрано: {subset['total_collected'].mean():.0f}")
                    print(f"  Средняя выживаемость: {subset['avg_survival'].mean()*100:.1f}%")
                    print(f"  Исследовано клеток: {subset['exploration'].mean():.0f}")
                    print(f"  Эффективность: {subset['efficiency'].mean():.1f} ресурсов/агента")
        
        # Лучший результат
        best_energy = df_summary.loc[df_summary['final_energy'].idxmax()]
        best_collected = df_summary.loc[df_summary['total_collected'].idxmax()]
        
        print("\n" + "="*60)
        print("ЛУЧШИЕ РЕЗУЛЬТАТЫ:")
        print(f"  Макс. энергия: {best_energy['final_energy']:.1f} (мир {best_energy.name})")
        print(f"  Макс. сбор: {best_collected['total_collected']:.0f} (мир {best_collected.name})")
        print("="*60)
        
        print("\nОтчёт сохранён в analysis_summary.csv")

def main():
    """Главная функция"""
    print("="*60)
    print("NeuroPPO Simulator - Анализ результатов")
    print("="*60)
    
    # Создаём анализатор
    analyzer = NeuroPPOAnalyzer()
    
    if len(analyzer.data) == 0:
        print("Ошибка: Не найдено CSV файлов со статистикой!")
        print("Убедитесь, что в папке есть файлы stats_*.csv")
        return
    
    # Построение графиков
    print("\nПостроение графиков...")
    
    analyzer.plot_energy_over_time()
    analyzer.plot_collected_resources()
    analyzer.plot_survival_rate()
    analyzer.plot_comparison_bars()
    analyzer.plot_heatmap_correlation()
    analyzer.plot_dynamic_phase_analysis()
    
    # Генерация отчёта
    analyzer.generate_report()
    
    print("\nАнализ завершён! Все графики сохранены.")

if __name__ == "__main__":
    main()