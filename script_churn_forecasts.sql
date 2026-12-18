CREATE SCHEMA IF NOT EXISTS churn_project;

SET search_path TO churn_project;


CREATE TABLE activity (
    activity_id INTEGER PRIMARY KEY,
    customer_id INTEGER,
    activity_date DATE,
    sessions INTEGER,
    minutes INTEGER
);

SET search_path TO churn_project;

INSERT INTO activity (
    activity_id,
    customer_id,
    activity_date,
    sessions,
    minutes
)
VALUES
(1, 1, '2026-04-16', 3, 52),
(2, 1, '2026-04-23', 1, 8),
(3, 1, '2026-04-26', 1, 24);

DELETE FROM activity
WHERE activity_id IN (1, 2, 3);

SELECT *
FROM activity;


SELECT COUNT(*)
FROM activity;

SELECT *
FROM activity;


CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    age INTEGER,
    country VARCHAR(50),
    registered_on DATE
);


SELECT *
FROM customers;

SELECT COUNT(*) 
FROM customers;

SELECT *
FROM customers
ORDER BY customer_id
LIMIT 10;


CREATE TABLE payments (
    payment_id INTEGER PRIMARY KEY,
    subscription_id INTEGER,
    payment_date DATE,
    amount INTEGER,
    status VARCHAR(20)
);

SELECT *
FROM payments;


CREATE TABLE subscriptions (
    subscription_id INTEGER PRIMARY KEY,
    customer_id INTEGER,
    tariff VARCHAR(20),
    monthly_price INTEGER,
    start_date DATE,
    cancellation_date DATE
);


SELECT *
FROM subscriptions;

SELECT COUNT(*)
FROM subscriptions;


CREATE TABLE support_tickets (
    ticket_id INTEGER PRIMARY KEY,
    customer_id INTEGER,
    created_date DATE,
    topic VARCHAR(30),
    resolved_date DATE
);

SELECT *
FROM support_tickets
;



1. Исследование клиентской базы
Руководству необходимо понять, насколько серьёзна проблема оттока и какие категории
пользователей требуют особого внимания. Подготовьте краткий аналитический отчёт за
исторические периоды.
1) Сколько действующих клиентов было на 1 июля и 1 сентября? Сколько из них отменили
подписку в следующие 30 дней и какова доля таких клиентов?
2) На каком тарифе доля оттока выше? Укажите количество клиентов и ушедших
пользователей по каждому тарифу, чтобы сравнение было содержательным.
3) Чем отличаются ушедшие и оставшиеся клиенты по активности, неуспешным попыткам
оплаты и обращениям в поддержку за период до даты прогноза?

SELECT * FROM activity;
SELECT * FROM customers;
SELECT * FROM payments;
SELECT * FROM subscriptions;
SELECT * FROM support_tickets;


--1) Сначала создаём две даты анализа
WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01' AS report_date
),

--2) Находим действующих клиентов
active_customers AS (
    SELECT
        r.report_date,
        s.customer_id,
        s.cancellation_date
    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
)

SELECT
    report_date,
    --3) Считаем количество действующих клиентов
    COUNT(DISTINCT customer_id) AS active_customers,
     --4) Считаем ушедших клиентов
    COUNT(DISTINCT customer_id) FILTER (
        WHERE cancellation_date > report_date
          AND cancellation_date <= report_date + 30
    ) AS churned_customers,
  	--5) Считаем процент оттока
    ROUND(
        COUNT(DISTINCT customer_id) FILTER (
            WHERE cancellation_date > report_date
              AND cancellation_date <= report_date + 30
        ) * 100.0 / COUNT(DISTINCT customer_id),
        2
    ) AS churn_rate_percent
FROM active_customers
--6) Группируем по датам
GROUP BY report_date
ORDER BY report_date;




--Дата анализа: 1 июля или 1 сентября
-- Отбираем действующих клиентов
-- Подписка началась и ещё не отменена
-- Считаем всех действующих клиентов
-- Среди них ищем отменивших подписку в следующие 30 дней
-- Рассчитываем долю оттока в процентах

--На 1 июля 2026 года количество действующих клиентов составляло 2739 человек. 
--В следующие 30 дней подписку отменили 253 клиента, доля оттока составила 9,24%.
--На 1 сентября 2026 года количество действующих клиентов увеличилось до 2933 человек. 
--За следующие 30 дней также ушли 253 клиента, однако доля оттока снизилась до 8,63%.
-- Таким образом, наблюдается рост клиентской базы и небольшое снижение относительного уровня оттока.


--количество действующих клиентов на 026-07-01 и 2026-09-01
SELECT
    DATE '2026-07-01' AS report_date,
    COUNT(DISTINCT customer_id) AS active_customers
FROM subscriptions
WHERE start_date <= DATE '2026-07-01'
  AND (
      cancellation_date IS NULL
      OR cancellation_date > DATE '2026-07-01'
  )

UNION ALL

SELECT
    DATE '2026-09-01' AS report_date,
    COUNT(DISTINCT customer_id) AS active_customers
FROM subscriptions
WHERE start_date <= DATE '2026-09-01'
  AND (
      cancellation_date IS NULL
      OR cancellation_date > DATE '2026-09-01'
  );


--Сколько из них отменили подписку в следующие 30 дней и какова доля таких клиентов
WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
),

active_customers AS (
    SELECT
        r.report_date,
        s.customer_id,
        s.cancellation_date
    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
)

SELECT
    report_date,
    COUNT(DISTINCT customer_id) AS active_customers,

    COUNT(DISTINCT customer_id) FILTER (
        WHERE cancellation_date <= report_date + 30
    ) AS churned_customers,

    ROUND(
        COUNT(DISTINCT customer_id) FILTER (
            WHERE cancellation_date <= report_date + 30
        ) * 100.0
        / COUNT(DISTINCT customer_id),
        2
    ) AS churn_rate_percent

FROM active_customers
GROUP BY report_date
ORDER BY report_date;







WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
),

active_customers AS (
    SELECT
        r.report_date,
        s.customer_id,
        s.tariff,
        s.cancellation_date
    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
)
--На каком тарифе доля оттока выше?
SELECT
    report_date,
    tariff,

    COUNT(DISTINCT customer_id) AS active_customers,

    COUNT(DISTINCT customer_id) FILTER (
        WHERE cancellation_date > report_date
          AND cancellation_date <= report_date + 30
    ) AS churned_customers,

    ROUND(
        COUNT(DISTINCT customer_id) FILTER (
            WHERE cancellation_date > report_date
              AND cancellation_date <= report_date + 30
        ) * 100.0
        / COUNT(DISTINCT customer_id),
        2
    ) AS churn_rate_percent

FROM active_customers
GROUP BY report_date, tariff
ORDER BY report_date, tariff;


--Укажите количество клиентов и ушедших пользователей по каждому тарифу, чтобы сравнение было содержательным.
WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
),

active_customers AS (
    SELECT
        r.report_date,
        s.customer_id,
        s.tariff,
        s.cancellation_date
    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
)

SELECT
    report_date,
    tariff,
    COUNT(DISTINCT customer_id) AS active_customers,

    COUNT(DISTINCT customer_id) FILTER (
        WHERE cancellation_date <= report_date + 30
    ) AS churned_customers,

    ROUND(
        COUNT(DISTINCT customer_id) FILTER (
            WHERE cancellation_date <= report_date + 30
        ) * 100.0
        / NULLIF(COUNT(DISTINCT customer_id), 0),
        2
    ) AS churn_rate_percent

FROM active_customers
GROUP BY report_date, tariff
ORDER BY report_date, tariff;


-- Чем отличаются ушедшие и оставшиеся клиенты по активности, неуспешным попыткам оплаты и обращениям в поддержку за период до даты прогноза?

WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
),

-- 1. Действующие клиенты и их принадлежность к группе
active_customers AS (
    SELECT
        r.report_date,
        s.customer_id,
        CASE
            WHEN s.cancellation_date > r.report_date
             AND s.cancellation_date <= r.report_date + 30
            THEN 'Ушедшие'
            ELSE 'Оставшиеся'
        END AS customer_group
    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
),

-- 2. Активность за последние 30 дней
activity_stats AS (
    SELECT
        c.report_date,
        c.customer_id,
        COUNT(DISTINCT a.activity_date) AS active_days,
        COALESCE(SUM(a.sessions), 0) AS total_sessions,
        COALESCE(SUM(a.minutes), 0) AS total_minutes
    FROM active_customers c
    LEFT JOIN activity a
        ON a.customer_id = c.customer_id
        AND a.activity_date >= c.report_date - 30
        AND a.activity_date < c.report_date
    GROUP BY c.report_date, c.customer_id
),

-- 3. Неуспешные платежи за последние 30 дней
payment_stats AS (
    SELECT
        c.report_date,
        c.customer_id,
        COUNT(p.payment_id) AS failed_payments
    FROM active_customers c
    LEFT JOIN payments p
        ON p.subscription_id IN (
            SELECT s.subscription_id
            FROM subscriptions s
            WHERE s.customer_id = c.customer_id
        )
        AND p.payment_date >= c.report_date - 30
        AND p.payment_date < c.report_date
        AND p.status = 'failed'
    GROUP BY c.report_date, c.customer_id
),

-- 4. Обращения в поддержку за последние 30 дней
support_stats AS (
    SELECT
        c.report_date,
        c.customer_id,
        COUNT(t.ticket_id) AS support_tickets
    FROM active_customers c
    LEFT JOIN support_tickets t
        ON t.customer_id = c.customer_id
        AND t.created_date >= c.report_date - 30
        AND t.created_date < c.report_date
    GROUP BY c.report_date, c.customer_id
)

-- 5. Сравниваем ушедших и оставшихся
SELECT
    c.report_date,
    c.customer_group,
    COUNT(*) AS customers,

    ROUND(AVG(a.active_days), 2) AS avg_active_days,
    ROUND(AVG(a.total_sessions), 2) AS avg_sessions,
    ROUND(AVG(a.total_minutes), 2) AS avg_minutes,

    ROUND(AVG(p.failed_payments), 2) AS avg_failed_payments,
    ROUND(AVG(t.support_tickets), 2) AS avg_support_tickets

FROM active_customers c
JOIN activity_stats a
    ON a.report_date = c.report_date
    AND a.customer_id = c.customer_id
JOIN payment_stats p
    ON p.report_date = c.report_date
    AND p.customer_id = c.customer_id
JOIN support_stats t
    ON t.report_date = c.report_date
    AND t.customer_id = c.customer_id

GROUP BY c.report_date, c.customer_group
ORDER BY c.report_date, c.customer_group;

-- Наибольшая доля оттока наблюдается среди пользователей тарифа Basic: 9,91% на 1 июля и 9,11% на 1 сентября. 
--На тарифе Standard показатели составили 8,88% и 8,33% соответственно. 
-- Наименьшая доля оттока зафиксирована на тарифе Premium — 8,46% и 8,19%.
--Таким образом, пользователи тарифа Basic требуют повышенного внимания со стороны команды удержания. 
-- При этом количество клиентов на тарифе Basic также является наибольшим, поэтому этот сегмент представляет особый интерес для анализа.


2. Аналитическая витрина клиентов
Для каждой из трёх дат подготовьте набор данных, в котором одна строка соответствует
одному действующему клиенту. Сформируйте характеристики, необходимые для
последующей оценки риска.
Группа Показатели
Клиент и подписка Возраст, тариф, цена подписки, число дней с начала подписки.
Платежи Общая сумма успешных платежей и средняя сумма успешного платежа за
всю доступную историю; количество неуспешных попыток за последние
30 дней.
Активность Количество дней с последней активностью; число активных дней и общее
время в сервисе за последние 30 дней; изменение числа активных дней
относительно предшествующих 30 дней.
Поддержка Количество обращений за последние 30 дней.
Сравнение с тарифом Разница между числом активных дней клиента за последние 30 дней и
средним числом активных дней действующих клиентов того же тарифа.
Правила расчётов. Последние 30 дней — период до даты прогноза, не включая её;
предшествующие 30 дней — непосредственно перед ним. Для клиентов без активности
число активных дней равно нулю, а дата последней активности отсутствует. Средний
платёж при отсутствии успешных платежей неизвестен. Не допускайте повторного учёта
платежей или событий.
Исторические витрины должны содержать фактический исход за последующие 30 дней; ноябрьская
витрина — только доступные характеристики. Подготовка витрин выполняется в PostgreSQL.


-- Перед сборкой витрины проверим, что на каждую дату у клиента не бывает двух действующих подписок. 
-- Это важно: иначе в витрине появятся дубли клиентов
WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
    UNION ALL
    SELECT DATE '2026-11-01'
)

SELECT
    r.report_date,
    s.customer_id,
    COUNT(*) AS subscription_count
FROM report_dates r
JOIN subscriptions s
    ON s.start_date <= r.report_date
    AND (
        s.cancellation_date IS NULL
        OR s.cancellation_date > r.report_date
    )
GROUP BY
    r.report_date,
    s.customer_id
HAVING COUNT(*) > 1
ORDER BY
    r.report_date,
    s.customer_id;


--КЛИЕНТ И ПОДПИСКА
-- Создаём список действующих клиентов на три даты
--Сначала получим основу будущей витрины: клиент, дата прогноза, тариф, цена подписки, возраст и стаж подписки в днях.

WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
    UNION ALL
    SELECT DATE '2026-11-01'
)

SELECT
    r.report_date,
    s.customer_id,
    c.age,
    s.tariff,
    s.monthly_price,
    s.start_date,
    r.report_date - s.start_date AS subscription_days

FROM report_dates r

JOIN subscriptions s
    ON s.start_date <= r.report_date
    AND (
        s.cancellation_date IS NULL
        OR s.cancellation_date > r.report_date
    )

JOIN customers c
    ON c.customer_id = s.customer_id

ORDER BY
    r.report_date,
    s.customer_id;

--проверяю кол-во строк, чтобы убедиться что витрина не потеряла клиентов
WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
    UNION ALL
    SELECT DATE '2026-11-01'
)

SELECT
    r.report_date,
    COUNT(DISTINCT s.customer_id) AS customers_count
FROM report_dates r
JOIN subscriptions s
    ON s.start_date <= r.report_date
    AND (
        s.cancellation_date IS NULL
        OR s.cancellation_date > r.report_date
    )
JOIN customers c
    ON c.customer_id = s.customer_id
GROUP BY r.report_date
ORDER BY r.report_date;

--ПЛАТЕЖИ
-- платежи, проверяю какие статусы есть в таблице payments
SELECT
    status,
    COUNT(*) AS payments_count
FROM payments
GROUP BY status
ORDER BY status;


--Теперь рассчитаем три показателя для каждого клиента на 
--каждую дату прогноза:
--1. total_paid — общая сумма успешных платежей за всю доступную 
--историю до даты прогноза.
-- 2. avg_paid — средняя сумма успешного платежа за этот период.
-- 3. failed_last_30 — количество неуспешных попыток за 
--последние 30 дней до даты прогноз

WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
    UNION ALL
    SELECT DATE '2026-11-01'
),
active_customers AS (
    SELECT
        r.report_date,
        s.customer_id
    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
)
SELECT
    c.report_date,
    c.customer_id,

    COALESCE(
        SUM(p.amount) FILTER (
            WHERE p.status = 'paid'
              AND p.payment_date < c.report_date
        ), 0
    ) AS total_paid,

	ROUND(
	    AVG(p.amount) FILTER (
	        WHERE p.status = 'paid'
	          AND p.payment_date < c.report_date
	    ),
	    2
	) AS avg_paid,

    COUNT(p.payment_id) FILTER (
        WHERE p.status = 'failed'
          AND p.payment_date >= c.report_date - 30
          AND p.payment_date < c.report_date
    ) AS failed_last_30

FROM active_customers c
LEFT JOIN subscriptions s
    ON s.customer_id = c.customer_id
LEFT JOIN payments p
    ON p.subscription_id = s.subscription_id
GROUP BY
    c.report_date,
    c.customer_id
ORDER BY
    c.report_date,
    c.customer_id;

-- АКТИВНОСТЬ
-- Переходим к блоку «Активность»
--1. last_activity_date — дата последней активности за всю 
--историю до даты прогноза.
--2. days_since_last_activity — сколько дней прошло с 
--последней активности.
--3. active_days_last_30 — количество дней с активностью 
--за последние 30 дней.
--4. total_minutes_last_30 — общее время в сервисе за 
--последние 30 дней.
--5. active_days_change — изменение количества активных 
--дней относительно предыдущих 30 дней.

WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
    UNION ALL
    SELECT DATE '2026-11-01'
),
active_customers AS (
    SELECT
        r.report_date,
        s.customer_id
    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
)
SELECT
    c.report_date,
    c.customer_id,

    MAX(a.activity_date) AS last_activity_date,

    c.report_date - MAX(a.activity_date)
        AS days_since_last_activity,

    COUNT(DISTINCT a.activity_date) FILTER (
        WHERE a.activity_date >= c.report_date - 30
          AND a.activity_date < c.report_date
    ) AS active_days_last_30,

    COALESCE(
        SUM(a.minutes) FILTER (
            WHERE a.activity_date >= c.report_date - 30
              AND a.activity_date < c.report_date
        ), 0
    ) AS total_minutes_last_30,

    COUNT(DISTINCT a.activity_date) FILTER (
        WHERE a.activity_date >= c.report_date - 30
          AND a.activity_date < c.report_date
    )
    -
    COUNT(DISTINCT a.activity_date) FILTER (
        WHERE a.activity_date >= c.report_date - 60
          AND a.activity_date < c.report_date - 30
    ) AS active_days_change

FROM active_customers c
LEFT JOIN activity a
    ON a.customer_id = c.customer_id
   AND a.activity_date < c.report_date

GROUP BY
    c.report_date,
    c.customer_id

ORDER BY
    c.report_date,
    c.customer_id;


--Как читать active_days_change:
--- Положительное число — активность выросла.
--- Отрицательное — снизилась.
--- Ноль — не изменилась.

--Разберём первую строку — клиент № 1:
--last_activity_date	23.06.2026	Последняя активность
--days_since_last_activity Прошло 8 дней
--active_days_last_30 Был активен 4 дня за последние 30 дней
--total_minutes_last_30 Провёл в сервисе 79 минут
--active_days_change На 3 активных дня больше, чем за предыдущие 30 дней


--ПОДДЕРЖКА
--считаем кол-во обращений в поддержку за последние 30 дней
-- до даты прогноза

WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
    UNION ALL
    SELECT DATE '2026-11-01'
),
active_customers AS (
    SELECT
        r.report_date,
        s.customer_id
    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
)
SELECT
    c.report_date,
    c.customer_id,

    COUNT(t.ticket_id) AS support_tickets_last_30

FROM active_customers c
LEFT JOIN support_tickets t
    ON t.customer_id = c.customer_id
   AND t.created_date >= c.report_date - 30
   AND t.created_date < c.report_date

GROUP BY
    c.report_date,
    c.customer_id

ORDER BY
    c.report_date,
    c.customer_id;


SELECT
    c.report_date,
    c.customer_id,
    COUNT(t.ticket_id) AS support_tickets_last_30
FROM active_customers c
LEFT JOIN support_tickets t
    ON t.customer_id = c.customer_id
   AND t.created_date >= c.report_date - 30
   AND t.created_date < c.report_date
GROUP BY
    c.report_date,
    c.customer_id
HAVING COUNT(t.ticket_id) > 1
ORDER BY
    c.report_date,

    
 --хочу посмотреть где обращений было больше 1
    WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
    UNION ALL
    SELECT DATE '2026-11-01'
),
active_customers AS (
    SELECT
        r.report_date,
        s.customer_id
    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
)
SELECT
    c.report_date,
    c.customer_id,
    COUNT(t.ticket_id) AS support_tickets_last_30
FROM active_customers c
LEFT JOIN support_tickets t
    ON t.customer_id = c.customer_id
   AND t.created_date >= c.report_date - 30
   AND t.created_date < c.report_date
GROUP BY
    c.report_date,
    c.customer_id
HAVING COUNT(t.ticket_id) > 1
ORDER BY
    c.report_date,
    c.customer_id;
 
 
 --СРАВНЕНИЕ С ТАРИФОМ
 --Нужно для каждого клиента рассчитать:
--- среднее количество активных дней за последние 30 дней 
--у клиентов того же тарифа;
--- разницу между активностью конкретного клиента и этим средним.
--Разница = Активные дни клиента - Среднее по тарифу
--Например, если клиент был активен 8 дней, а среднее по его 
--тарифу — 6 дней, разница составит +2.
 
 --Здесь удобно использовать оконную функцию 
 --AVG() OVER (PARTITION BY ...)
 
 WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
    UNION ALL
    SELECT DATE '2026-11-01'
),
active_customers AS (
    SELECT
        r.report_date,
        s.customer_id,
        s.tariff
    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
),
activity_stats AS (
    SELECT
        c.report_date,
        c.customer_id,
        c.tariff,

        COUNT(DISTINCT a.activity_date) AS active_days_last_30

    FROM active_customers c
    LEFT JOIN activity a
        ON a.customer_id = c.customer_id
       AND a.activity_date >= c.report_date - 30
       AND a.activity_date < c.report_date

    GROUP BY
        c.report_date,
        c.customer_id,
        c.tariff
)
SELECT
    report_date,
    customer_id,
    tariff,
    active_days_last_30,

    ROUND(
        AVG(active_days_last_30) OVER (
            PARTITION BY report_date, tariff
        ),
        2
    ) AS avg_active_days_tariff,

    ROUND(
        active_days_last_30
        - AVG(active_days_last_30) OVER (
            PARTITION BY report_date, tariff
        ),
        2
    ) AS active_days_vs_tariff

FROM activity_stats
ORDER BY
    report_date,
    tariff,
    customer_id;
 

--- AVG() — вычисляет среднее количество активных дней.
--- PARTITION BY report_date, tariff — разделяет клиентов на
-- группы по дате прогноза и тарифу.
--- Каждый клиент сравнивается со средним значением своей группы.




--Создадим таблицу customer_vitrine
--Следующий шаг — объединить все признаки в одну витрину, 
--где одна строка соответствует одному клиенту на одну дату 
--прогноза.
--Также добавим целевую переменную churn: для июля и сентября 
--— фактический исход следующих 30 дней, для ноября — NULL, 
--поскольку будущий исход ещё неизвестен.
CREATE TABLE customer_vitrine AS

WITH report_dates AS (
    SELECT DATE '2026-07-01' AS report_date
    UNION ALL
    SELECT DATE '2026-09-01'
    UNION ALL
    SELECT DATE '2026-11-01'
),

-- 1. Клиенты и подписки
base AS (
    SELECT
        r.report_date,
        s.customer_id,
        c.age,
        s.tariff,
        s.monthly_price,
        s.start_date,
        s.cancellation_date,
        r.report_date - s.start_date AS subscription_days

    FROM report_dates r
    JOIN subscriptions s
        ON s.start_date <= r.report_date
        AND (
            s.cancellation_date IS NULL
            OR s.cancellation_date > r.report_date
        )
    JOIN customers c
        ON c.customer_id = s.customer_id
),

-- 2. Платежи
payment_stats AS (
    SELECT
        b.report_date,
        b.customer_id,

        COALESCE(
            SUM(p.amount) FILTER (
                WHERE p.status = 'paid'
                  AND p.payment_date < b.report_date
            ), 0
        ) AS total_paid,

        ROUND(
            AVG(p.amount) FILTER (
                WHERE p.status = 'paid'
                  AND p.payment_date < b.report_date
            ), 2
        ) AS avg_paid,

        COUNT(p.payment_id) FILTER (
            WHERE p.status = 'failed'
              AND p.payment_date >= b.report_date - 30
              AND p.payment_date < b.report_date
        ) AS failed_last_30

    FROM base b
    LEFT JOIN subscriptions s
        ON s.customer_id = b.customer_id
    LEFT JOIN payments p
        ON p.subscription_id = s.subscription_id

    GROUP BY
        b.report_date,
        b.customer_id
),

-- 3. Активность
activity_stats AS (
    SELECT
        b.report_date,
        b.customer_id,

        MAX(a.activity_date) AS last_activity_date,

        b.report_date - MAX(a.activity_date)
            AS days_since_last_activity,

        COUNT(DISTINCT a.activity_date) FILTER (
            WHERE a.activity_date >= b.report_date - 30
              AND a.activity_date < b.report_date
        ) AS active_days_last_30,

        COALESCE(
            SUM(a.minutes) FILTER (
                WHERE a.activity_date >= b.report_date - 30
                  AND a.activity_date < b.report_date
            ), 0
        ) AS total_minutes_last_30,

        COUNT(DISTINCT a.activity_date) FILTER (
            WHERE a.activity_date >= b.report_date - 30
              AND a.activity_date < b.report_date
        )
        -
        COUNT(DISTINCT a.activity_date) FILTER (
            WHERE a.activity_date >= b.report_date - 60
              AND a.activity_date < b.report_date - 30
        ) AS active_days_change

    FROM base b
    LEFT JOIN activity a
        ON a.customer_id = b.customer_id
       AND a.activity_date < b.report_date

    GROUP BY
        b.report_date,
        b.customer_id
),

-- 4. Обращения в поддержку
support_stats AS (
    SELECT
        b.report_date,
        b.customer_id,
        COUNT(t.ticket_id) AS support_tickets_last_30

    FROM base b
    LEFT JOIN support_tickets t
        ON t.customer_id = b.customer_id
       AND t.created_date >= b.report_date - 30
       AND t.created_date < b.report_date

    GROUP BY
        b.report_date,
        b.customer_id
),

-- 5. Сравнение с тарифом
tariff_stats AS (
    SELECT
        a.*,

        ROUND(
            AVG(a.active_days_last_30) OVER (
                PARTITION BY a.report_date, b.tariff
            ), 2
        ) AS avg_active_days_tariff

    FROM activity_stats a
    JOIN base b
        ON b.report_date = a.report_date
       AND b.customer_id = a.customer_id
)

-- 6. Итоговая витрина
SELECT
    b.report_date,
    b.customer_id,
    b.age,
    b.tariff,
    b.monthly_price,
    b.subscription_days,

    p.total_paid,
    p.avg_paid,
    p.failed_last_30,

    t.last_activity_date,
    t.days_since_last_activity,
    t.active_days_last_30,
    t.total_minutes_last_30,
    t.active_days_change,

    COALESCE(s.support_tickets_last_30, 0)
        AS support_tickets_last_30,

    t.avg_active_days_tariff,

    ROUND(
        t.active_days_last_30 - t.avg_active_days_tariff,
        2
    ) AS active_days_vs_tariff,

    CASE
        WHEN b.report_date = DATE '2026-11-01'
            THEN NULL
        WHEN b.cancellation_date > b.report_date
         AND b.cancellation_date <= b.report_date + 30
            THEN 1
        ELSE 0
    END AS churn

FROM base b

LEFT JOIN payment_stats p
    ON p.report_date = b.report_date
   AND p.customer_id = b.customer_id

LEFT JOIN tariff_stats t
    ON t.report_date = b.report_date
   AND t.customer_id = b.customer_id

LEFT JOIN support_stats s
    ON s.report_date = b.report_date
   AND s.customer_id = b.customer_id;


--проверка
SELECT * FROM customer_vitrine;

--проверка
SELECT
    report_date,
    COUNT(*) AS rows_count,
    COUNT(DISTINCT customer_id) AS customers_count
FROM customer_vitrine
GROUP BY report_date
ORDER BY report_date;



--проверка целевой переменной
--сколько клиентов ушло и осталось в исторических витринах
SELECT
    report_date,
    churn,
    COUNT(*) AS customers_count
FROM customer_vitrine
WHERE churn IS NOT NULL
GROUP BY
    report_date,
    churn
ORDER BY
    report_date,
    churn;



Прогноз и бизнес-результат
3. Оцените качество витрин, пропуски, распределения ключевых показателей и баланс
классов. Определите, какие различия в поведении наиболее заметны между ушедшими и
оставшимися клиентами. Подготовьте данные для сравнения моделей.


--Проверим пропуски и значения в витрине
SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (WHERE age IS NULL) AS null_age,
    COUNT(*) FILTER (WHERE tariff IS NULL) AS null_tariff,
    COUNT(*) FILTER (WHERE avg_paid IS NULL) AS null_avg_paid,
    COUNT(*) FILTER (WHERE active_days_last_30 IS NULL) AS null_active_days,
    COUNT(*) FILTER (WHERE support_tickets_last_30 IS NULL) AS null_support
FROM customer_vitrine;

--сравним ушедших и оставшихся клиентов
-- смотрим средние показатели по двум группам отдельно 
--для июля и сентября.
SELECT
    report_date,
    churn,
    COUNT(*) AS customers_count,
    ROUND(AVG(active_days_last_30), 2) AS avg_active_days,
    ROUND(AVG(total_minutes_last_30), 2) AS avg_minutes,
    ROUND(AVG(failed_last_30), 2) AS avg_failed_payments,
    ROUND(AVG(support_tickets_last_30), 2) AS avg_support_tickets,
    ROUND(AVG(days_since_last_activity), 2) AS avg_days_since_activity,
    ROUND(AVG(active_days_change), 2) AS avg_active_days_change
FROM customer_vitrine
WHERE churn IS NOT NULL
GROUP BY report_date, churn
ORDER BY report_date, churn;

--Основные результаты сравнения
--Показатель					Оставшиеся	Ушедшие
--Активные дни за 30 дней		6,45–6,84	2,99–3,02
--Время в сервисе, мин.			283–308		87–98
--Неуспешные платежи			0,06–0,07	0,15
--Обращения в поддержку			0,18–0,19	0,40–0,42
--Дней с последней активности	6,99–7,05	13,06–14,93
--Изменение активных дней		+0,66–0,83	от −0,08 до 0

--Ушедшие клиенты демонстрируют существенно более низкую 
--активность: в среднем около 3 активных дней за последние 30 
--дней против 6,5–6,8 у оставшихся. Время использования 
--сервиса у ушедших клиентов примерно втрое меньше.
--Кроме того, ушедшие клиенты дольше не проявляли активность,
-- чаще сталкивались с неуспешными платежами и чаще обращались в поддержку. Изменение активности также показывает, что у оставшихся клиентов она растёт, а у ушедших практически не меняется или снижается.
--Таким образом, снижение активности, увеличение времени с 
--последнего посещения, проблемы с оплатой и обращения в 
--поддержку могут быть важными признаками риска оттока.

--Проверим распределения показателей
--Средних значений недостаточно, поэтому посмотрим 
--медианы и квартили
SELECT
    report_date,
    churn,
    PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY active_days_last_30) AS active_days_q1,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY active_days_last_30) AS active_days_median,
    PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY active_days_last_30) AS active_days_q3,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_minutes_last_30) AS minutes_median,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_since_last_activity) AS inactivity_median,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY failed_last_30) AS failed_median,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY support_tickets_last_30) AS support_median
FROM customer_vitrine
WHERE churn IS NOT NULL
GROUP BY report_date, churn
ORDER BY report_date, churn;

--Медианы подтверждают наши предыдущие выводы:
--- Активность: у оставшихся медиана 5–6 дней, 
--у ушедших — 2 дня.
--- Время в сервисе: 140–156 минут против 42–45 минут.
--- Давность последней активности: 3 дня против 8 дней.
--- Платежи и поддержка: медиана равна нулю в обеих группах. 
--Это не означает отсутствия различий — их лучше оценивать 
--по средним значениям, которые мы уже рассчитали.


--Теперь подготовим данные для сравнения моделей
--Разделим исторические данные на обучающую и тестовую 
--выборки:
--- июль — обучающая выборка;
--- сентябрь — тестовая выборка;
--- ноябрь — данные для будущего прогноза.
--Создадим две таблицы

CREATE TABLE train_data AS
SELECT *
FROM customer_vitrine
WHERE report_date = DATE '2026-07-01'
  AND churn IS NOT NULL;

CREATE TABLE test_data AS
SELECT *
FROM customer_vitrine
WHERE report_date = DATE '2026-09-01'
  AND churn IS NOT NULL;

CREATE TABLE prediction_data AS
SELECT *
FROM customer_vitrine
WHERE report_date = DATE '2026-11-01';

--Важный момент: report_date, customer_id и churn не 
--должны попадать в признаки модели. 
--churn — целевая переменная, а первые два поля — 
--идентификаторы и дата среза.

SELECT * FROM train_data;

--проверяем размеры:
SELECT 'train' AS dataset, COUNT(*) AS rows_count,
       COUNT(churn) AS target_count
FROM train_data

UNION ALL

SELECT 'test', COUNT(*), COUNT(churn)
FROM test_data

UNION ALL

SELECT 'prediction', COUNT(*), COUNT(churn)
FROM prediction_data;


--Следующий шаг — переносим данные в Python


--Создадим таблицу в PostgreSQL
CREATE TABLE churn_project.churn_forecasts (
    customer_id BIGINT,
    forecast_date DATE,
    churn_probability NUMERIC(8, 7),
    risk_group VARCHAR(10),
    PRIMARY KEY (customer_id, forecast_date)
);

SELECT COUNT(*)
FROM churn_project.churn_forecasts;

SELECT * FROM churn_project.churn_forecasts;

--получим 100 клиентов с самым высоким риском оттока.

SELECT
    customer_id,
    forecast_date,
    churn_probability,
    risk_group
FROM churn_project.churn_forecasts
ORDER BY churn_probability DESC
LIMIT 100;




--Осталось проверить распределение всех клиентов
-- по трём группам риска, чтобы зафиксировать 
--результат в отчёте.

SELECT
    risk_group,
    COUNT(*) AS customers_count,
    ROUND(AVG(churn_probability), 3) AS avg_probability
FROM churn_project.churn_forecasts
GROUP BY risk_group
ORDER BY
    CASE risk_group
        WHEN 'High' THEN 1
        WHEN 'Medium' THEN 2
        WHEN 'Low' THEN 3
    END;


### 7. Формирование списка клиентов для удержания

С помощью выбранной модели Logistic Regression 
рассчитана вероятность оттока для всех 2967 
действующих клиентов на 1 ноября 2026 года. 
Результаты сохранены в таблице 
`churn_project.churn_forecasts` в PostgreSQL.

Для сегментации клиентов установлены следующие 
пороги:
- **High** — вероятность оттока от 70%;
- **Medium** — от 50% до 70%;
- **Low** — менее 50%.

Распределение клиентов:
- High — 641 клиент (средняя вероятность оттока 79,4%);
- Medium — 1016 клиентов (60,2%);
- Low — 1310 клиентов (29,9%).

Для первоочередной работы команды удержания 
сформирован список из 100 клиентов с 
наибольшей прогнозной вероятностью оттока. 
Вероятности в этой группе находятся в диапазоне 
от 86,5% до 98,5%.

Таким образом, компания получила ранжированный 
список потенциально уходящих клиентов,
который можно использовать для планирования 
мероприятий по удержанию. 
Прогнозные значения отражают оценки модели, 
а не подтверждённый факт будущего оттока.


