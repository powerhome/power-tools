# frozen_string_literal: true

require "spec_helper"

RSpec.describe "DataTaster with generated columns", type: :integration do
  include DatabaseHelper

  let(:yaml_path) { File.join(__dir__, "..", "..", "fixtures", "generated_columns_tables.yml") }

  def create_answers_table(client, database)
    client.query(<<~SQL.squish)
      CREATE TABLE `#{database}`.answers (
        id INT PRIMARY KEY,
        answer_id INT NULL,
        answer_key BIGINT AS (COALESCE(answer_id, 0)) STORED,
        doubled_id INT AS (id * 2) VIRTUAL,
        label VARCHAR(20)
      )
    SQL
  end

  before do
    create_answers_table(source_db_client, source_db_name)
    create_answers_table(dump_db_client, dump_db_name)
    source_db_client.query("INSERT INTO answers (id, answer_id, label) VALUES (1, NULL, 'first'), (2, 7, 'second')")
    configure_data_taster(list: [yaml_path])
  end

  after do
    source_db_client.query("DROP TABLE IF EXISTS answers")
    dump_db_client.query("DROP TABLE IF EXISTS answers")
  end

  def dumped_answers
    dump_db_client.query("SELECT id, answer_id, answer_key, doubled_id, label FROM answers ORDER BY id").to_a
  end

  let(:expected_answers) do
    [
      { "id" => 1, "answer_id" => nil, "answer_key" => 0, "doubled_id" => 2, "label" => "first" },
      { "id" => 2, "answer_id" => 7, "answer_key" => 7, "doubled_id" => 4, "label" => "second" },
    ]
  end

  it "copies the other columns on the server and lets MySQL compute the generated ones" do
    DataTaster.sample!

    expect(dumped_answers).to eq(expected_answers)
  end

  context "when the source is on another server" do
    before { allow(DataTaster.config.output).to receive(:copies_on_server?).and_return(false) }

    it "inserts the other columns and lets MySQL compute the generated ones" do
      DataTaster.sample!

      expect(dumped_answers).to eq(expected_answers)
    end
  end
end
