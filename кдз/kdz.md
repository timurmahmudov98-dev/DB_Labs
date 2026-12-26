# проверка наличия триггеров, курсоров, процедур, представлений.

## тестовый пример, проверяющий, что INNER JOIN работает
```SQL
SELECT
    c.client_id,
    c.name AS client_name,
    c.client_type,
    v.vehicle_id,
    v.reg_number,
    v.vin
FROM CLIENT AS  c
INNER JOIN VEHICLE v
    ON c.client_id = v.owner_id;
```
## Проверка функций 

### количество договоров

```SQL
SELECT
    client_id,
    name,
    dbo.fn_ClientPolicyCount(client_id) AS policy_count
FROM dbo.CLIENT;
```

### договоры конкретного пользователя
```SQL
SELECT *
FROM dbo.fn_ClientPolicies(1);
```
### сумма выплат каждого клиента по договорам
```SQL

BEGIN TRANSACTION;

DECLARE @ClientId INT =
    (SELECT client_id FROM dbo.POLICY WHERE policy_id = 1);

DECLARE @Before DECIMAL(14,2) = dbo.fn_ClientTotalPayout(@ClientId);

INSERT INTO dbo.CLAIM (policy_id, event_date, damage_amount, payout_amount)
VALUES (1, CAST(GETDATE() AS DATE), 10000, 5000);

DECLARE @After DECIMAL(14,2) = dbo.fn_ClientTotalPayout(@ClientId);

SELECT @Before AS before_total,
       @After  AS after_total,
       CASE WHEN @After - @Before = 5000
            THEN N'Тест пройден'
            ELSE N'Тест не пройден'
       END AS result;

ROLLBACK TRANSACTION;
```

### Расчет премии
```SQL
SELECT dbo.fn_CalculatePremium(4000, 1.44);
```
## Проверка процедур

### добавление клиента
```SQL
USE OSAGO;
GO

BEGIN TRANSACTION;

EXEC dbo.usp_AddClient
    @ClientType = N'физ',
    @Name       = N'Тестовый клиент',
    @DocNumber  = N'0000000001',
    @Phone      = N'+79990000000';

SELECT client_id, client_type, name, doc_number, phone, is_archived
FROM dbo.CLIENT
WHERE doc_number = N'0000000001';

ROLLBACK TRANSACTION;
```

## Архивирование
```SQL
USE OSAGO;
GO

BEGIN TRANSACTION;

DECLARE @ClientId INT = 1;
DECLARE @Reason NVARCHAR(255) = N'Проверка работы процедуры архивирования';

EXEC dbo.usp_ArchiveClient
    @ClientId = @ClientId,
    @Reason = @Reason;

SELECT
    client_id,
    name,
    is_archived,
    archived_at,
    archive_reason
FROM CLIENT
WHERE client_id = @ClientId;

ROLLBACK TRANSACTION;
```

## Договор закончился
```SQL
USE OSAGO;
GO

BEGIN TRANSACTION;

-- 1. Делаем договор с ID 1 действующим, но с истёкшим сроком
UPDATE dbo.POLICY
SET start_date = '2025-01-01',
    end_date   = '2025-12-31',
    status     = N'действует'
WHERE policy_id = 1;

-- 3. Запуск процедуры
EXEC dbo.usp_CloseExpiredPolicies;

-- 4. После запуска: статус «закончен»
SELECT policy_id, policy_number, end_date, status
FROM dbo.POLICY
WHERE policy_id = 1;

ROLLBACK TRANSACTION;
```

## Проверка триггеров:

### Триггер для CLAIM
```SQL
BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE TOP (1) dbo.CLAIM
    SET damage_amount = 1000, payout_amount = 2000;

    PRINT N'Ошибки нет: триггер не сработал или таблица CLAIM пуста.';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    SELECT ERROR_NUMBER() AS error_number, ERROR_MESSAGE() AS error_message;
END CATCH;  
```

### Триггер для POLICY
```SQL
BEGIN TRY
BEGIN TRANSACTION
   UPDATE POLICY 
   SET client_id = 2
   WHERE policy_id = 1;
PRINT N'триггер не сработал';
ROLLBACK TRANSACTION
END TRY
BEGIN CATCH
   IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
   SELECT ERROR_NUMBER() AS err_num, ERROR_MESSAGE() AS err_message;
END CATCH
```
является ли владельцем
```SQL
SELECT p.policy_id, v.owner_id
FROM POLICY AS p
INNER JOIN dbo.VEHICLE AS v ON v.vehicle_id = p.vehicle_id
WHERE p.policy_id = 1;
```
### Автоматическое устанавливание даты архивации
```SQL
BEGIN TRANSACTION;

DECLARE @Id INT =
    (SELECT TOP (1) client_id FROM dbo.CLIENT WHERE is_archived = 0);

UPDATE dbo.CLIENT
SET is_archived = 1, archive_reason = N'Тест'
WHERE client_id = @Id;

SELECT client_id, is_archived, archived_at
FROM dbo.CLIENT
WHERE client_id = @Id;

ROLLBACK TRANSACTION;
```