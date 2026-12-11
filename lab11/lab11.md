# Лабораторной работа №11.  Обработка ошибок и транзакции.

## Задача 1: Журналирование ошибок.
Вам необходимо реализовать скрипт на Transact-SQL для удаления заказов и при этом необходимо
обрабатывать любые ошибки, возникающие во время удаления.

### 1. Выбросите ошибку для несуществующих заказов.
В настоящее время для удаления данных по заказу используется следующий код:
```SQL
DECLARE @SalesOrderID int = <ID_заказа_для_удаления>
DELETE FROM SalesLT.SalesOrderDetail WHERE SalesOrderID = @SalesOrderID;
DELETE FROM SalesLT.SalesOrderHeader WHERE SalesOrderID = @SalesOrderID;
```

Этот код всегда выполняется успешно, даже если указанный заказ не существует. Измените код так,
чтобы проверить существование заказа с указанным идентификатором, прежде чем пытаться его
удалить. Если заказ не существует, то Ваш код должен выбросить ошибку: «Заказ #<SalesOrderID> не
существует». В противном случае он должен удалить данные по заказу.

#### Решение-запрос:
```SQL
-- 0 - ID заказа который не существует
DECLARE @SalesOrderID int = 0; 

IF NOT EXISTS (SELECT 1
               FROM SalesLT.SalesOrderHeader
               WHERE SalesOrderID = @SalesOrderID)
BEGIN
    DECLARE @ErrorMessage nvarchar(200) =
        N'Заказ #' + CAST(@SalesOrderID AS nvarchar(20)) + N' не существует';

    THROW 50001, @ErrorMessage, 1;
END
ELSE
BEGIN
    DELETE FROM SalesLT.SalesOrderDetail WHERE SalesOrderID = @SalesOrderID;
    DELETE FROM SalesLT.SalesOrderHeader WHERE SalesOrderID = @SalesOrderID;
END
```
#### Вывод программы:
![картинка 1](./images/1_1.png)

#### А если заказ существует:
```SQL
DECLARE @SalesOrderID int = 71947;

IF NOT EXISTS (SELECT 1
               FROM SalesLT.SalesOrderHeader
               WHERE SalesOrderID = @SalesOrderID)
BEGIN
    DECLARE @ErrorMessage nvarchar(200) =
        N'Заказ #' + CAST(@SalesOrderID AS nvarchar(20)) + N' не существует';

    THROW 50001, @ErrorMessage, 1;
END
ELSE
BEGIN
    DELETE FROM SalesLT.SalesOrderDetail WHERE SalesOrderID = @SalesOrderID;
    DELETE FROM SalesLT.SalesOrderHeader WHERE SalesOrderID = @SalesOrderID;
END
```
#### Вывод программы:
![картинка 2](./images/1_1_if_exists.png)

**Работает!**

### 2. Обработка ошибок.
Сейчас Ваш код выбрасывает ошибку, если указанный заказ не существует. Теперь Вы должны дописать
свой код, чтобы поймать эту (или любую другую) ошибку и вывести сообщение об ошибке в
пользовательский интерфейс с помощью команды PRINT.

#### Решение-запрос:
```SQL
DECLARE @SalesOrderID int = 0;

BEGIN TRY
    IF NOT EXISTS (SELECT 1
                   FROM SalesLT.SalesOrderHeader
                   WHERE SalesOrderID = @SalesOrderID)
    BEGIN
        DECLARE @ErrorMessage nvarchar(200) =
            N'Заказ #' + CAST(@SalesOrderID AS nvarchar(20)) + N' не существует';

        THROW 50001, @ErrorMessage, 1;
    END
    ELSE
    BEGIN
        DELETE FROM SalesLT.SalesOrderDetail WHERE SalesOrderID = @SalesOrderID;
        DELETE FROM SalesLT.SalesOrderHeader WHERE SalesOrderID = @SalesOrderID;
    END
END TRY
BEGIN CATCH
    PRINT N'Произошла ошибка: ' + ERROR_MESSAGE();
END CATCH
```
#### Вывод программы:
![картинка 3](./images/1_2.png)

## Задача 2. Обеспечение согласованности данных.
Вы внедрили логику обработки ошибок в некоторый код на Transact-SQL, который удаляет заказанные
товары и заголовки заказов. Тем не менее, Вы обеспокоены тем, что в результате сбоя (например, при
отключении электропитания) Ваш скрипт приведет к несогласованности данных в виде оставшихся
заголовков заказов, для которых данные по товарам были удалены.

### 1. Внедрение транзакций.
Усовершенствуйте Ваш код, созданный в предыдущем задании, чтобы два оператора DELETE
рассматривались как единая транзакция. В обработчике ошибок измените код так, чтобы, если
транзакция находится в процессе выполнения, она бы отменялась, и ошибка пробрасывалась в
клиентское приложение. Если транзакция не выполняется, то обработчик ошибок должен просто
напечатать сообщение об ошибке (PRINT).

Чтобы проверить транзакции, добавьте инструкцию THROW между двумя операторами DELETE для
имитации возникновения ошибки. При тестировании с действительным (существующим в БД)
идентификатором заказа, ошибка должна быть повторно выброшена обработчиком ошибок, и никакие
строки не должны быть удалены из таблиц.

```SQL
-- 71774 - реальный ID, у него 2 записи
DECLARE @SalesOrderID int = 71774;

BEGIN TRY
    IF NOT EXISTS (SELECT 1
                   FROM SalesLT.SalesOrderHeader
                   WHERE SalesOrderID = @SalesOrderID)
    BEGIN
        DECLARE @ErrorMessage nvarchar(200) =
            N'Заказ #' + CAST(@SalesOrderID AS nvarchar(20)) + N' не существует';

        THROW 50001, @ErrorMessage, 1;
    END
    ELSE
    BEGIN
        BEGIN TRANSACTION;

        DELETE FROM SalesLT.SalesOrderDetail WHERE SalesOrderID = @SalesOrderID;

        -- Имитация ошибки для проверки транзакции (после тестирования удалить)
        THROW 50002, N'Имитация сбоя между операторами DELETE', 1;

        DELETE FROM SalesLT.SalesOrderHeader WHERE SalesOrderID = @SalesOrderID;

        COMMIT TRANSACTION;
    END
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
        THROW;   -- повторный выброс ошибки в клиентское приложение
    END
    ELSE
    BEGIN
        PRINT N'Произошла ошибка: ' + ERROR_MESSAGE();
    END
END CATCH
```
#### Вывод программы:
![картинка 4](./images/2_1.png)


