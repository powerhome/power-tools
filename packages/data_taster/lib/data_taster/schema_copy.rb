# frozen_string_literal: true

module DataTaster
  # Creates each target table from the source's definition, so the target never needs a schema of its own
  class SchemaCopy
    # Copied once the other tables match the source, so the target's migration status matches its schema
    COPIED_LAST = ["schema_migrations"].freeze

    def initialize(output)
      @output = output
    end

    def recreate_table(table_name)
      output.write_statement("DROP TABLE IF EXISTS #{output.qualified_table_name(table_name)}")
      output.write_statement(source.create_table_statement(table_name))
    end

    # The source's schema can change while the sample runs. Yields each table created on the source since the first
    # pass, and each whose definition no longer matches the target, so it can be copied again, and drops each table the
    # source dropped. Tables the first pass dropped stay dropped. Then yields the tables copied last.
    def finish(copied_tables, &copy)
      current_tables = TableOrder.new(source.table_names).to_a - COPIED_LAST
      (copied_tables - current_tables - COPIED_LAST).each do |table_name|
        output.write_statement("DROP TABLE IF EXISTS #{output.qualified_table_name(table_name)}")
      end

      copy_changed_tables(current_tables, copied_tables, &copy)
      (COPIED_LAST & copied_tables).each(&copy)
    end

  private

    attr_reader :output

    def copy_changed_tables(current_tables, copied_tables)
      target_tables = target_table_names
      current_tables.each do |table_name|
        next unless changed?(table_name, copied_tables, target_tables)

        DataTaster.logger.info("#{table_name} changed on the source during the sample; copying it again")
        yield table_name
      end
    end

    def source
      DataTaster.config.source
    end

    def changed?(table_name, copied_tables, target_tables)
      return !copied_tables.include?(table_name) unless target_tables.include?(table_name)

      comparable(target_create_table_statement(table_name)) != comparable(source.create_table_statement(table_name))
    end

    def target_table_names
      output.target_client.query("SHOW TABLES").map { |row| row[row.keys.first] }
    end

    def target_create_table_statement(table_name)
      quoted_table = "#{ExportContext.quote_ident(output.target_database)}.#{ExportContext.quote_ident(table_name)}"
      output.target_client.query("SHOW CREATE TABLE #{quoted_table}").first["Create Table"]
    end

    def comparable(statement)
      statement.sub(/ AUTO_INCREMENT=\d+/, "")
    end
  end
end
