
import streamlit as st
import pandas as pd
import numpy as np

# --------------------------------------------------
# НАСТРОЙКИ
# --------------------------------------------------

st.set_page_config(
    page_title="Прогнозирование оттока клиентов",
    page_icon="📊",
    layout="wide"
)

st.title("📊 Прогнозирование оттока клиентов")
st.caption("Аналитика клиентской базы и прогнозирование оттока подписчиков")

# --------------------------------------------------
# ЗАГРУЗКА ДАННЫХ
# --------------------------------------------------

@st.cache_data
def load_data():
    train = pd.read_csv("train_data.csv")
    test = pd.read_csv("test_data.csv")
    forecasts = pd.read_csv("churn_forecasts_november.csv")
    top_100 = pd.read_csv("top_100_customers_november.csv")

    return train, test, forecasts, top_100


try:
    train, test, forecasts, top_100 = load_data()
except FileNotFoundError as error:
    st.error(f"Не найден файл: {error.filename}")
    st.stop()


# --------------------------------------------------
# БОКОВОЕ МЕНЮ
# --------------------------------------------------

page = st.sidebar.radio(
    "Разделы проекта",
    [
        "Обзор проекта",
        "Анализ клиентской базы",
        "Сравнение моделей",
        "Прогноз оттока",
        "Клиенты для удержания"
    ]
)


# --------------------------------------------------
# 1. ОБЗОР ПРОЕКТА
# --------------------------------------------------

if page == "Обзор проекта":

    st.header("Обзор проекта")

    st.markdown("""
    **Цель проекта** — разработать модель машинного обучения,
    которая заранее выявляет клиентов с высоким риском отмены подписки.

    Прогноз позволяет команде удержания своевременно выявлять
    потенциально уходящих клиентов и планировать работу с ними.
    """)

    col1, col2, col3 = st.columns(3)

    col1.metric(
        "Июль 2026 — обучение",
        f"{len(train):,}".replace(",", " ")
    )

    col2.metric(
        "Сентябрь 2026 — тестирование",
        f"{len(test):,}".replace(",", " ")
    )

    col3.metric(
        "Ноябрь 2026 — прогноз",
        f"{len(forecasts):,}".replace(",", " ")
    )

    st.divider()

    st.subheader("Этапы проекта")

    st.markdown("""
    1. **SQL-аналитика** — исследование клиентской базы и исторического оттока.
    2. **Подготовка данных** — формирование признаков для машинного обучения.
    3. **Обучение моделей** — Logistic Regression, Random Forest,
       Gradient Boosting, MLP и TabNet.
    4. **Оценка качества** — сравнение моделей по Precision, Recall,
       F1-score и ROC-AUC.
    5. **Прогнозирование** — оценка риска оттока действующих клиентов
       на 1 ноября 2026 года.
    6. **Сегментация** — выделение групп риска и формирование списка
       клиентов для удержания.
    """)

    st.info(
        "Основная выбранная модель проекта — Logistic Regression."
    )


# --------------------------------------------------
# 2. АНАЛИЗ КЛИЕНТСКОЙ БАЗЫ
# --------------------------------------------------

elif page == "Анализ клиентской базы":

    st.header("Анализ клиентской базы")

    st.markdown(
        "Сравнение исторических данных за июль и сентябрь 2026 года."
    )

    def get_churn_stats(data):
        total = len(data)
        churned = (data["churn"] == 1).sum()
        active = (data["churn"] == 0).sum()

        return {
            "Всего клиентов": total,
            "Остались": active,
            "Отток": churned,
            "Доля оттока": churned / total * 100
        }

    july = get_churn_stats(train)
    september = get_churn_stats(test)

    stats = pd.DataFrame(
        [july, september],
        index=["1 июля", "1 сентября"]
    )

    col1, col2 = st.columns(2)

    with col1:
        st.subheader("1 июля 2026")
        st.metric("Клиентов", f"{july['Всего клиентов']:,}".replace(",", " "))
        st.metric("Ушли", july["Отток"])
        st.metric("Доля оттока", f"{july['Доля оттока']:.1f}%")

    with col2:
        st.subheader("1 сентября 2026")
        st.metric("Клиентов", f"{september['Всего клиентов']:,}".replace(",", " "))
        st.metric("Ушли", september["Отток"])
        st.metric("Доля оттока", f"{september['Доля оттока']:.1f}%")

    st.divider()

    st.subheader("Сравнение количества клиентов")

    chart_data = pd.DataFrame({
        "Остались": [july["Остались"], september["Остались"]],
        "Отток": [july["Отток"], september["Отток"]]
    }, index=["Июль", "Сентябрь"])

    st.bar_chart(chart_data)

    if "tariff" in train.columns:
        st.divider()
        st.subheader("Отток по тарифам")

        tariff_data = train.groupby("tariff")["churn"].agg(
            ["count", "sum", "mean"]
        )

        tariff_data.columns = [
            "Всего клиентов",
            "Ушли",
            "Доля оттока"
        ]

        tariff_data["Доля оттока"] *= 100

        st.dataframe(
            tariff_data.style.format({
                "Доля оттока": "{:.1f}%"
            }),
            use_container_width=True
        )

    st.caption(
        "Исторические данные: обучающая выборка — июль, "
        "тестовая выборка — сентябрь."
    )

    st.divider()

    st.subheader("Аналитические выводы")

    st.markdown("""
    - В июле доля оттока составила 9,2%, в сентябре — 8,6%.
    - Абсолютное количество ушедших клиентов в обоих периодах одинаковое — 253.
    - Несмотря на увеличение клиентской базы, доля оттока немного снизилась.
    - Для более глубокого анализа важно учитывать тариф, активность клиентов,
    платежную дисциплину и обращения в поддержку.
    """)

# --------------------------------------------------
# 3. СРАВНЕНИЕ МОДЕЛЕЙ
# --------------------------------------------------

elif page == "Сравнение моделей":

    st.header("Сравнение моделей машинного обучения")

    st.markdown(
        "Основной акцент при оценке моделей сделан на выявлении "
        "клиентов, которые могут отменить подписку."
    )

    models = pd.DataFrame({
        "Модель": [
            "Logistic Regression",
            "Random Forest",
            "Gradient Boosting",
            "MLP",
            "TabNet"
        ],
        "Precision": [0.14, 0.18, 0.30, 0.12, 0.22],
        "Recall": [0.83, 0.43, 0.04, 0.45, 0.41],
        "F1-score": [0.25, 0.25, 0.07, 0.19, 0.29],
        "ROC-AUC": [0.7499, 0.7102, 0.7297, 0.6133, 0.7304]
    })

    st.dataframe(
        models.style.format({
            "Precision": "{:.2f}",
            "Recall": "{:.2f}",
            "F1-score": "{:.2f}",
            "ROC-AUC": "{:.4f}"
        }),
        use_container_width=True,
        hide_index=True
    )

    st.subheader("Сравнение Recall")

    recall_chart = models.set_index("Модель")[["Recall"]]
    st.bar_chart(recall_chart)

    st.subheader("Выбранная модель")

    col1, col2 = st.columns(2)

    col1.metric("ROC-AUC", "0.7499")
    col2.metric("Recall класса оттока", "83%")

    st.success(
        "Выбрана Logistic Regression. На тестовой выборке "
        "модель выявила 209 из 253 клиентов, фактически ушедших "
        "в сентябрьском периоде."
    )

    st.markdown("""
    **Интерпретация результата**

    - Recall = 0.83 означает, что модель обнаружила 83% клиентов,
    фактически ушедших в тестовом периоде.
    - Precision = 0.14 показывает, что среди отмеченных моделью
    клиентов около 14% действительно относились к классу оттока.
    - ROC-AUC = 0.7499 показывает способность модели различать
    клиентов двух классов.

    Для задачи удержания мы отдали приоритет Recall,
    поскольку важно не пропустить потенциально уходящих клиентов.
    """)

    st.markdown("""
    **Почему выбрана Logistic Regression?**

    Logistic Regression показала наилучший результат по Recall (0.83)
    и ROC-AUC (0.7499) среди сравниваемых моделей.

    TabNet показала лучший F1-score (0.29) и Precision (0.22),
    однако её Recall составил 0.41.

    Для задачи удержания клиентов важнее обнаружить как можно
    больше потенциально уходящих клиентов, поэтому основным
    критерием выбора стал Recall.

    Logistic Regression позволяет выявить больше клиентов
    с риском оттока, хотя сопровождается большим количеством
    ложных срабатываний.
    """)


# --------------------------------------------------
# 4. ПРОГНОЗ ОТТОКА
# --------------------------------------------------

elif page == "Прогноз оттока":

    st.header("Прогноз оттока на 1 ноября 2026 года")

    total = len(forecasts)

    risk_counts = (
        forecasts["risk_group"]
        .value_counts()
        .reindex(["High", "Medium", "Low"], fill_value=0)
    )

    high = int(risk_counts["High"])
    medium = int(risk_counts["Medium"])
    low = int(risk_counts["Low"])

    col1, col2, col3, col4 = st.columns(4)

    col1.metric("Всего клиентов", f"{total:,}".replace(",", " "))
    col2.metric("High", high)
    col3.metric("Medium", medium)
    col4.metric("Low", low)

    st.divider()

    st.subheader("Распределение по группам риска")

    risk_chart = pd.DataFrame({
        "Количество клиентов": risk_counts
    })

    st.bar_chart(risk_chart)

    st.subheader("Доля каждой группы")

    for group, count in risk_counts.items():
        percentage = count / total * 100

        st.write(f"**{group} — {count} клиентов ({percentage:.1f}%)**")
        st.progress(float(percentage / 100))

    st.divider()

    st.subheader("Средняя вероятность оттока")

    avg_probability = (
        forecasts.groupby("risk_group")["churn_probability"]
        .mean()
        .reindex(["High", "Medium", "Low"])
    )

    avg_data = pd.DataFrame({
        "Средняя вероятность": avg_probability
    })

    st.bar_chart(avg_data)

    st.caption(
        "Прогнозные вероятности являются оценками модели, "
        "а не подтверждёнными фактами будущего оттока."
    )

    st.divider()
    st.subheader("Выводы по прогнозу")

    st.markdown("""
    - В группу высокого риска вошёл 641 клиент (21,6% базы).
    - Ещё 1016 клиентов (34,2%) относятся к средней группе риска.
    - Таким образом, 55,8% клиентской базы требуют внимания команды удержания.
    - В первую очередь рекомендуется работать с клиентами высокого риска,
    предлагая им персональные условия и помощь.
    """)

# --------------------------------------------------
# 5. КЛИЕНТЫ ДЛЯ УДЕРЖАНИЯ
# --------------------------------------------------


elif page == "Клиенты для удержания":

    st.header("Топ-100 клиентов для удержания")

    st.markdown("""
    Список клиентов с наиболее высокой прогнозной вероятностью
    оттока. Эти клиенты рекомендованы для первоочередной работы
    команды удержания.
    """)

    if not top_100.empty:

        min_probability = top_100["churn_probability"].min()
        max_probability = top_100["churn_probability"].max()

        col1, col2, col3 = st.columns(3)

        col1.metric("Клиентов в списке", len(top_100))
        col2.metric(
            "Минимальная вероятность",
            f"{min_probability:.1%}"
        )
        col3.metric(
            "Максимальная вероятность",
            f"{max_probability:.1%}"
        )

        st.caption(
            "Все 100 клиентов имеют высокий уровень риска. "
            "Прогнозная вероятность оттока находится в диапазоне "
            f"от {min_probability:.1%} до {max_probability:.1%}."
        )

    st.divider()

    st.subheader("Список клиентов")

    search_id = st.text_input(
        "Поиск клиента по customer_id",
        placeholder="Введите ID клиента"
    )

    filtered = top_100.copy()

    if search_id.strip():
        filtered = filtered[
            filtered["customer_id"].astype(str).str.contains(
                search_id.strip(),
                case=False
            )
        ]

    st.dataframe(
        filtered.sort_values(
            "churn_probability",
            ascending=False
        ),
        use_container_width=True,
        hide_index=True
    )

    csv = top_100.to_csv(index=False).encode("utf-8-sig")

    st.download_button(
        label="📥 Скачать список топ-100",
        data=csv,
        file_name="top_100_customers_november.csv",
        mime="text/csv"
    )

    st.divider()

    st.subheader("Рекомендации команде удержания")

    st.markdown("""
    - Начать работу с клиентами из представленного списка.
    - В первую очередь связаться с клиентами с максимальной
      прогнозной вероятностью оттока.
    - Изучить историю активности, платежей и обращений в поддержку.
    - Подготовить персональные предложения для снижения риска ухода.
    """)


# --------------------------------------------------
# ПОДВАЛ
# --------------------------------------------------

st.divider()

st.caption(
    "Учебный аналитический проект | Прогнозирование оттока клиентов | 2026"
)
