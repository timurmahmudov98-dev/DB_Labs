--1.1
DECLARE @SalesOrderID int = <ID_заказа_для_удаления>;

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

--1.2
DECLARE @SalesOrderID int = <ID_заказа_для_удаления>;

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

--2.1
DECLARE @SalesOrderID int = <ID_существующего_заказа>;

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