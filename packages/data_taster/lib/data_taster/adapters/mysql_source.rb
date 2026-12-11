# frozen_string_literal: true

module DataTaster
  class MysqlSource
    attr_reader :source_client

    def initialize(source_client:)
      @source_client = Adapters.wrap(source_client)
    end

    def query(sql)
      source_client.query(sql)
    end

    def database
      source_client.query_options[:database]
    end

    def table_names
      query("SHOW tables").map { |row| row[row.keys.first] }
    end

    def create_table_statement(table_name)
      quoted_table = "#{ExportContext.quote_ident(database)}.#{ExportContext.quote_ident(table_name)}"
      query("SHOW CREATE TABLE #{quoted_table}").first["Create Table"]
    end

    # MySQL rejects an INSERT that names a generated column, even when it inserts no rows
    def insertable_columns(table_name)
      query(<<~SQL.squish).map { |row| row["column_name"] }
        SELECT COLUMN_NAME AS column_name
        FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = '#{source_client.escape(database)}'
          AND TABLE_NAME = '#{source_client.escape(table_name)}'
          AND EXTRA NOT LIKE '%VIRTUAL GENERATED%'
          AND EXTRA NOT LIKE '%STORED GENERATED%'
        ORDER BY ORDINAL_POSITION
      SQL
    end
  end
end
