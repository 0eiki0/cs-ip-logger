# frozen_string_literal: true

class CreateCsIpReviewsAndPairs < ActiveRecord::Migration[7.0]
  def change
    # Als erledigt markierte Überschneidungen. user_ids = Konten zum Zeitpunkt
    # der Markierung; kommt ein neues Konto dazu, gilt der Eintrag wieder als offen.
    create_table :cs_ip_reviews do |t|
      t.string :ip_key, null: false
      t.integer :user_ids, array: true, null: false, default: []
      t.integer :reviewed_by_id
      t.text :note
      t.timestamps
    end
    add_index :cs_ip_reviews, :ip_key, unique: true

    # Erlaubte Kontenpaare (z. B. Geschwister): lösen keine Meldung aus.
    # Immer user_id_a < user_id_b.
    create_table :cs_ip_allowed_pairs do |t|
      t.integer :user_id_a, null: false
      t.integer :user_id_b, null: false
      t.text :note
      t.integer :created_by_id
      t.timestamps
    end
    add_index :cs_ip_allowed_pairs, %i[user_id_a user_id_b], unique: true
    add_index :cs_ip_allowed_pairs, :user_id_b
  end
end
