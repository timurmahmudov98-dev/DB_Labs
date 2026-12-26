# Лабораторная работа №12. Программирование на Transact-SQL.

## Задача 1. Поиск значения в таблице.
Вам необходимо написать скрипт, который осуществляет поиск текстовой строки во всех текстовых
столбцах таблицы. Вы планируете при нахождении текста в любом столбце таблицы считать, что
объект реального мира, представленный строкой в БД, содержит искомое значение и должен
попасть в результат.

### 1. Напишите код для получения всех текстовых столбцов в таблице товаров.
Поскольку искать данные Вам необходимо только в строковых столбцах таблицы, Вам необходимо
получить список всех названий столбцов со строковым типом (char, nchar, varchar, nvarchar, text,
ntext) из таблицы товаров. Поскольку Вы хотите написать код, пригодный для поиска данных в
любых таблицах, Вы принимаете решение об использовании названия таблицы и названия схемы
БД из локальных переменных). В результате Вы должны вернуть выборку со столбцами
**ColumnName** (название столбца) и **Type** (тип данных столбца), содержащую только текстовые
столбцы. Привести запрос для таблицы **SalesLT.Product**. 

#### Решение-запрос:
```SQL
DECLARE @SchemaName sysname = N'SalesLT';
DECLARE @TableName  sysname = N'Product';
DECLARE @Sql        nvarchar(max);

-- Имя текущей БД подставляется в текст запроса
SET @Sql = N'
SELECT COLUMN_NAME AS ColumnName,
       DATA_TYPE   AS [Type]
FROM ' + QUOTENAME(DB_NAME()) + N'.INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = @Schema
  AND TABLE_NAME   = @Table
  AND DATA_TYPE IN (N''char'', N''nchar'', N''varchar'',
                    N''nvarchar'', N''text'', N''ntext'')
ORDER BY ORDINAL_POSITION;';
-- sp_executesql выполняет SQL-запрос из строки и позволяет передавать в него параметры
EXECUTE sys.sp_executesql
    @Sql,
    N'@Schema sysname, @Table sysname',
    @Schema = @SchemaName,
    @Table  = @TableName;
```
#### Вывод программы:
![картинка 1](./images/1_1.png)

### 2. Напишите код, для поиска значения в текстовых столбцах таблицы.
Из предыдущего задания Вам стали известны для выбранной таблицы столбцы, в которых надо
осуществлять поиск. Теперь Вы решаете написать SQL-скрипт для создания строки SQL-запроса,
который возвращал бы те строки из таблицы, которые содержат искомое значение в любом
текстовом столбце. Взяв за основу запрос из предыдущего задания, напишите SQL-скрипт для
поиска произвольного значения (подстроки – значение для поиска необходимо задавать через
переменную) в текстовом столбце (строки) произвольной таблице (результирующий запрос должен
возвращать все столбцы из таблицы). Вы решаете позаботиться об отладке – для этого Вам
необходимо вывести текст сформированного SQL-запроса на экран с помощью оператора **PRINT**.

Для демонстрации работоспособности получившегося сценария выполните поиск значения «Bike»
в таблице **SalesLT.Product**.

#### Решение-запрос:
```SQL
DECLARE @schema  sysname      = N'SalesLT';
DECLARE @table   sysname      = N'Product';
DECLARE @search  nvarchar(100) = N'Bike';


DECLARE @likeCondition nvarchar(max) = N'';
DECLARE @colName       sysname;
DECLARE @colType       sysname;

-- Курсор по текстовым столбцам (DECLARE -> OPEN -> FETCH -> CLOSE -> DEALLOCATE)
DECLARE cCols CURSOR LOCAL FAST_FORWARD FOR
    SELECT c.COLUMN_NAME, c.DATA_TYPE
    FROM   INFORMATION_SCHEMA.COLUMNS AS c
    WHERE  c.TABLE_CATALOG = DB_NAME()
      AND  c.TABLE_SCHEMA  = @schema
      AND  c.TABLE_NAME    = @table
      AND  c.DATA_TYPE IN (N'char', N'nchar', N'varchar', N'nvarchar', N'text', N'ntext')
    ORDER BY c.ORDINAL_POSITION;

OPEN cCols;

WHILE (1 = 1)
BEGIN
    FETCH cCols INTO @colName, @colType;
    IF @@FETCH_STATUS <> 0 BREAK;

    -- Для каждого текстового столбца добавляем условие LIKE
    -- Экранируем имя столбца квадратными скобками
    SET @likeCondition = @likeCondition
        + CASE WHEN @likeCondition = N'' THEN N'' ELSE N' OR ' END
        + N'[' + @colName + N'] LIKE N''%' 
        + REPLACE(@search, N'''', N'''''')   -- экранирование одинарной кавычки
        + N'%''';
END

CLOSE cCols;
DEALLOCATE cCols;


DECLARE @sql nvarchar(max);

IF @likeCondition = N''
BEGIN
    -- В таблице нет текстовых столбцов — вернём пустой результат
    SET @sql = N'SELECT * FROM [' + @schema + N'].[' + @table + N'] WHERE 1 = 0;';
END
ELSE
BEGIN
    SET @sql = N'SELECT * FROM [' + @schema + N'].[' + @table + N']'
             + N' WHERE ' + @likeCondition + N';';
END

PRINT @sql;

EXEC sp_executesql @sql;
GO
```

#### Вывод программы:
![картинка 2](./images/1_2.png)

## Задача 2: Поиск значения во всей БД.
Вдохновленный тем, что умеете искать текст в любом столбце любой таблицы, Вы решаете не
останавливаться на достигнутом и осуществить поиск во всех таблицах БД во всех схемах.

### 1. Создание хранимой процедуры.
Вы решаете оформить результат, полученный в первой задаче, в виде хранимой процедуры с
именем **SalesLT.uspFindStringInTable**. На вход процедура должна принимать три строковых
параметра:
• **@schema** sysname – имя схемы
• **@table** sysname – имя таблицы
• **@stringToFind** nvarchar(2000) – подстрока, которую необходимо найти в таблице
В качестве результата хранимая процедура должна возвращать набор данных, состоящий из всех
столбцов таблицы и строк, в которых была найдена исходная подстрока. Дополнительно хранимая
процедура должна возвращать в качестве кода возврата (RETURN) количество строк в
результирующей выборке. Протестируйте хранимую процедуру с данными из задания 1.2.

#### Решение-запрос:
```SQL
CREATE OR ALTER PROCEDURE SalesLT.uspFindStringInTable
    @schema       sysname,
    @table        sysname,
    @stringToFind nvarchar(2000)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @colName   sysname;
    DECLARE @where     nvarchar(max) = N'';
    DECLARE @sql       nvarchar(max);
    DECLARE @pattern   nvarchar(4000);
    DECLARE @rowsFound int = 0;

    -- Спецсимволы LIKE ищем как обычный текст
    SET @pattern = N'%' +
        REPLACE(REPLACE(REPLACE(@stringToFind,
            N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';

    DECLARE cCols CURSOR LOCAL FAST_FORWARD FOR
        SELECT COLUMN_NAME
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_CATALOG = DB_NAME()
          AND TABLE_SCHEMA  = @schema
          AND TABLE_NAME    = @table
          AND DATA_TYPE IN (N'char', N'nchar', N'varchar',
                            N'nvarchar', N'text', N'ntext')
        ORDER BY ORDINAL_POSITION;

    OPEN cCols;

    WHILE 1 = 1
    BEGIN
        FETCH NEXT FROM cCols INTO @colName;
        IF @@FETCH_STATUS <> 0 BREAK;

        SET @where = @where
            + CASE WHEN @where = N'' THEN N'' ELSE N' OR ' END
            + QUOTENAME(@colName) + N' LIKE @pattern';
    END;

    CLOSE cCols;
    DEALLOCATE cCols;

    IF @where = N''
    BEGIN
        PRINT N'Таблица не найдена или в ней нет текстовых столбцов.';
        RETURN 0;
    END;

    -- @@ROWCOUNT считываем сразу после SELECT
    SET @sql = N'SELECT * FROM ' + QUOTENAME(@schema) + N'.' + QUOTENAME(@table)
             + N' WHERE ' + @where + N'; SET @rows = @@ROWCOUNT;';

    PRINT @sql;

    EXEC sys.sp_executesql
        @sql,
        N'@pattern nvarchar(4000), @rows int OUTPUT',
        @pattern = @pattern,
        @rows    = @rowsFound OUTPUT;

    RETURN @rowsFound;
END;
GO
```

#### Вывод программы:
![картинка 3](./images/2_1.png)

#### тест с данными из 1.2
```SQL
DECLARE @result int;

EXEC @result = SalesLT.uspFindStringInTable
    @schema       = N'SalesLT',
    @table        = N'Product',
    @stringToFind = N'Bike';

SELECT @result AS RowsFound;
```
![картинка 3.1](./images/2_1_test.png)

#### 2. Создание отчета по поиску значения в БД.
Создав хранимую процедуру для поиска подстроки в таблице Вы должны за счет использования
системного каталога получить из БД список всех таблиц во всех схемах и искать подстроку сразу во
всех таблицах. Результаты поиска по всей БД Ваше начальство просит предоставить в текстовом
виде: для каждой из таблиц, в которых Вы ищете подстроку, в отчете должна появиться одна из
записей (используется **PRINT**):
• В таблице **<схема>**.**<имя_таблицы>** не найдено строк совпадений
• В таблице **<схема>**.**<имя_таблицы>** найдено строк: <количество>


P.S.
Если у Вас осталось время после выполнения задания – постарайтесь предусмотреть
корректную обработку ошибок (например, при недостаточных правах доступа к таблице), чтобы
оповещать в отчете начальство о проблемах такого рода (требуется обработка ошибок, которые
могут произойти при выполнении хранимой процедуры).

#### Решение-запрос:
```SQL
CREATE OR ALTER PROCEDURE SalesLT.uspFindStringInTable
    @schema       sysname,
    @table        sysname,
    @stringToFind nvarchar(2000),
    @showRows     bit = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @colName   sysname;
    DECLARE @where     nvarchar(max) = N'';
    DECLARE @sql       nvarchar(max);
    DECLARE @pattern   nvarchar(4000);
    DECLARE @rowsFound int = 0;

    SET @pattern = N'%' +
        REPLACE(REPLACE(REPLACE(@stringToFind,
            N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';

    DECLARE cCols CURSOR LOCAL FAST_FORWARD FOR
        SELECT COLUMN_NAME
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_CATALOG = DB_NAME()
          AND TABLE_SCHEMA  = @schema
          AND TABLE_NAME    = @table
          AND DATA_TYPE IN (N'char', N'nchar', N'varchar',
                            N'nvarchar', N'text', N'ntext')
        ORDER BY ORDINAL_POSITION;

    OPEN cCols;
    WHILE 1 = 1
    BEGIN
        FETCH NEXT FROM cCols INTO @colName;
        IF @@FETCH_STATUS <> 0 BREAK;

        SET @where = @where
            + CASE WHEN @where = N'' THEN N'' ELSE N' OR ' END
            + QUOTENAME(@colName) + N' LIKE @pattern';
    END;
    CLOSE cCols;
    DEALLOCATE cCols;

    IF @where = N''
    BEGIN
        IF @showRows = 1
            PRINT N'Таблица не найдена или в ней нет текстовых столбцов.';
        RETURN 0;
    END;

    SET @sql = N' FROM ' + QUOTENAME(@schema) + N'.' + QUOTENAME(@table)
             + N' WHERE ' + @where + N';';

    IF @showRows = 1
    BEGIN
        SET @sql = N'SELECT *' + @sql + N' SET @rows = @@ROWCOUNT;';
        PRINT @sql;
    END
    ELSE
        SET @sql = N'SELECT @rows = COUNT(*)' + @sql;

    EXEC sys.sp_executesql
        @sql,
        N'@pattern nvarchar(4000), @rows int OUTPUT',
        @pattern = @pattern,
        @rows    = @rowsFound OUTPUT;

    RETURN @rowsFound;
END;
GO
```

#### Отчет по всей базе.
```SQL
SET NOCOUNT ON;

DECLARE @search nvarchar(2000) = N'Bike';
DECLARE @schema sysname;
DECLARE @table  sysname;
DECLARE @rows   int;

DECLARE cTables CURSOR LOCAL FAST_FORWARD FOR
    SELECT TABLE_SCHEMA, TABLE_NAME
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE = N'BASE TABLE'   -- без представлений
    ORDER BY TABLE_SCHEMA, TABLE_NAME;

OPEN cTables;
WHILE 1 = 1
BEGIN
    FETCH NEXT FROM cTables INTO @schema, @table;
    IF @@FETCH_STATUS <> 0 BREAK;

    BEGIN TRY
        EXEC @rows = SalesLT.uspFindStringInTable
            @schema = @schema, @table = @table,
            @stringToFind = @search, @showRows = 0;

        IF @rows = 0
            PRINT N'В таблице ' + @schema + N'.' + @table
                + N' не найдено строк совпадений';
        ELSE
            PRINT N'В таблице ' + @schema + N'.' + @table
                + N' найдено строк: ' + CAST(@rows AS nvarchar(20));
    END TRY
    BEGIN CATCH
        PRINT N'Ошибка при поиске в таблице ' + @schema + N'.' + @table
            + N': ' + ERROR_MESSAGE();
    END CATCH;
END;
CLOSE cTables;
DEALLOCATE cTables;
```

#### Вывод программы:
![картинка 4](./images/2_2.png)

