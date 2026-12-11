import { config } from '../src/config.js';
import { createPool } from '../src/db.js';

// This opt-in provisioning command needs a login allowed to create databases.
const master = createPool('master');
try {
  // CREATE DATABASE cannot run inside a transaction. A concurrent initializer may
  // create it after the existence check, so tolerate only that specific error.
  await master.query(
    `IF DB_ID(@p1) IS NULL
     BEGIN TRY
       DECLARE @command nvarchar(300) = N'CREATE DATABASE ' + QUOTENAME(@p1);
       EXEC sys.sp_executesql @command;
     END TRY
     BEGIN CATCH
       IF ERROR_NUMBER() <> 1801 THROW;
     END CATCH;`,
    [config.DB_NAME],
  );
} finally {
  await master.end();
}
