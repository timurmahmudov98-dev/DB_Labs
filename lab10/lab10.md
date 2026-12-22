# Лабораторная работа №10

## Задача 1. Создание скриптов для добавления заказов
Вам необходимо написать скрипты, которые упрощают добавление информации по новым заказам
в базу данных. Вы планируете создать скрипт для добавления записи заголовка заказа и отдельный
скрипт для добавления записей товаров заказа для указанного заголовка заказа. Оба скрипта
должны использовать переменные, чтобы облегчить их повторное использование.

### 1.1 Напишите код для добавления заголовка заказа
Ваш скрипт для добавления заголовка заказа должен позволять пользователям указывать значения
для даты заказа (столбец **OrderDate**), срока платежа (столбец **DueDate**) и идентификатора клиента
(столбец **CustomerID**). Идентификатор **SalesOrderID** должен быть сгенерирован автоматически –
необходимо использовать следующее значение для последовательности
**SalesLT.SalesOrderNumber** и присваиваться переменной. Затем скрипт должен добавить запись в
таблицу **SalesLT.SalesOrderHeader** с использованием этих значений и жестко
запрограммированного значения «CARGO TRANSPORT 5» для способа доставки и со значениями по
умолчанию или NULL для всех остальных столбцов.
После того, как скрипт добавил запись, он должен отобразить использованное значение
**SalesOrderID** с помощью команды PRINT.
Проверьте свой код со следующими значениями:
![картинка 1](./images/description_1_1.png)

```SQL
DECLARE @OrderDate  datetime = GETDATE();
DECLARE @DueDate    datetime = DATEADD(DAY, 7, GETDATE());
DECLARE @CustomerID int      = 1;
DECLARE @OrderID    int;

INSERT INTO SalesLT.SalesOrderHeader (OrderDate, DueDate, CustomerID, ShipMethod)
VALUES (@OrderDate, @DueDate, @CustomerID, 'CARGO TRANSPORT 5');

SET @OrderID = SCOPE_IDENTITY();

PRINT N'Использован SalesOrderID: ' + CAST(@OrderID AS nvarchar(20));
```
### Вывод программы:
![картинка 2](./images/1_1.png)


### 1.2. Напишите код, добавляющий товар к заказу
Скрипт для добавления товара в заказ должен позволять указывать идентификатор заказа,
идентификатор товара, проданное количество товара и цену за единицу товара. Затем скрипт
должен проверить, существует ли указанный идентификатор заказа в таблице
**SalesLT.SalesOrderHeader**. Если существует, то скрипт должен добавить данные по товару в таблицу
**SalesLT.SalesOrderDetail** (используя значения по умолчанию или NULL для неуказанных столбцов).
Если идентификатор заказа не существует в таблице **SalesLT.SalesOrderHeader**, то скрипт должен
выводить сообщение «Заказ не существует». Вы можете проверить наличие записи в таблице с
использованием предиката EXISTS.
Проверьте свой код со следующими значениями:
![картинка 3](./images/description_1_2.png)
Затем проверьте свой код вновь со следующими значениями:
![картинка 4](./images/description_1_2_2.png)

```SQL
DECLARE @OrderID   int   = 71947;
DECLARE @ProductID int   = 760;
DECLARE @Quantity  smallint = 1;
DECLARE @UnitPrice money = 782.99;

IF EXISTS (SELECT 1 FROM SalesLT.SalesOrderHeader WHERE SalesOrderID = @OrderID)
BEGIN
    INSERT INTO SalesLT.SalesOrderDetail (SalesOrderID, OrderQty, ProductID, UnitPrice)
    VALUES (@OrderID, @Quantity, @ProductID, @UnitPrice);

    PRINT N'Товар добавлен в заказ ' + CAST(@OrderID AS nvarchar(20));
END
ELSE
BEGIN
    PRINT N'Заказ не существует';
END
```
### Вывод программы:
![картинка 5](./images/1_2.png)


## Задача 2. Обновление цен на велосипеды (категория «Bikes»)
В компании Adventure Works определили, что средняя рыночная цена на велосипед составляет 2000
долларов США, а потребительское исследование показало, что максимальная цена, которую клиент
может заплатить за велосипед, составляет 5000 долларов США. Вам необходимо написать скрипт на
Transact-SQL, который постепенно увеличивает цену (в столбце **ListPrice**) для всех велосипедов на
10%, пока средняя цена велосипеда не будет по крайней мере такой же, как средняя по рынку, или
пока самый дорогой велосипед не будет стоить выше приемлемой максимальной цены, указанной
в потребительском исследовании.
### 2.1. Напишите цикл WHILE, чтобы обновить цены на велосипеды.
Цикл должен:
• Выполняться только в том случае, если средняя цена (в столбце **ListPrice**) товаров в
родительской категории «Bikes» меньше средней по рынку. Обратите внимание, что
категории товаров в родительской категории «Bikes» можно определить из представления
**SalesLT.vGetAllCategories**.
• Обновить все товары, находящиеся в родительской категории «Bikes», увеличив цену (в
столбце **ListPrice**) на 10%.
Определить новую среднюю и максимальную отпускную цену для товаров, находящихся в
родительской категории «Bikes».
• Если новая максимальная цена больше или равна максимально допустимой цене (5000
долларов США), выйти из цикла, а в противном случае – продолжить выполнение.


После завершения выполнения цикла выведите на экран методом PRINT среднюю цену
продаваемых велосипедов («Новая средняя цена на велосипед») и максимальную цену велосипеда
(«Новая максимальная цена велосипеда»).
После завершения выполнения цикла выведите на экран методом PRINT среднюю цену
продаваемых велосипедов («Новая средняя цена на велосипед») и максимальную цену велосипеда
(«Новая максимальная цена велосипеда»).

```SQL
DECLARE @MarketAverage money = 2000;   -- средняя цена по рынку
DECLARE @MaxAllowed    money = 5000;   -- максимально допустимая цена
DECLARE @AvgPrice      money;
DECLARE @MaxPrice      money;

-- Текущие значения для товаров из родительской категории Bikes
SELECT @AvgPrice = AVG(p.ListPrice),
       @MaxPrice = MAX(p.ListPrice)
FROM SalesLT.Product AS p
JOIN SalesLT.vGetAllCategories AS c
    ON p.ProductCategoryID = c.ProductCategoryID
WHERE c.ParentProductCategoryName = 'Bikes';

-- Цикл выполняется, только пока средняя цена меньше рыночной
WHILE @AvgPrice < @MarketAverage
BEGIN
    -- Увеличиваем цену всех велосипедов на 10%
    UPDATE p
    SET p.ListPrice = p.ListPrice * 1.10
    FROM SalesLT.Product AS p
    JOIN SalesLT.vGetAllCategories AS c
        ON p.ProductCategoryID = c.ProductCategoryID
    WHERE c.ParentProductCategoryName = 'Bikes';

    -- Пересчитываем среднюю и максимальную цену
    SELECT @AvgPrice = AVG(p.ListPrice),
           @MaxPrice = MAX(p.ListPrice)
    FROM SalesLT.Product AS p
    JOIN SalesLT.vGetAllCategories AS c
        ON p.ProductCategoryID = c.ProductCategoryID
    WHERE c.ParentProductCategoryName = 'Bikes';

    -- Если максимальная цена достигла предела, выходим из цикла
    IF @MaxPrice >= @MaxAllowed
        BREAK;
    ELSE
        CONTINUE;
END;

PRINT N'Новая средняя цена на велосипед: ' + CAST(@AvgPrice AS nvarchar(20));
PRINT N'Новая максимальная цена велосипеда: ' + CAST(@MaxPrice AS nvarchar(20));
```
### Вывод программы:
![картинка 6](./images/2_1.png)
