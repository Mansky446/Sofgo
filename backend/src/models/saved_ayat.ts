import type { MysqlClient, MysqlPoolClient } from "@db/mysql";

type SavedAyatRow = {
    id: number,
    user_id: number,
    surah_id: number,
    ayat_number: number,
    created_at: Date
};

class SavedAyatRepo {
    static async createTable(db: MysqlClient): Promise<void> {
        await db.execute(`CREATE TABLE IF NOT EXISTS saved_ayats (
            id INT PRIMARY KEY AUTO_INCREMENT,
            user_id INT NOT NULL,
            surah_id INT NOT NULL,
            ayat_number INT NOT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

            UNIQUE KEY uk_user_surah_ayat (user_id, surah_id, ayat_number),

            CONSTRAINT fk_saved_ayats_user
            FOREIGN KEY (user_id) REFERENCES users(id)
            ON DELETE CASCADE
            ON UPDATE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;`);
    }

    static async dropTable(db: MysqlClient): Promise<void> {
        await db.execute("DROP TABLE IF EXISTS saved_ayats;");
    }

    static async listByUser(db: MysqlPoolClient, userId: number): Promise<SavedAyatRow[]> {
        const result = await db.query(
            "SELECT id, user_id, surah_id, ayat_number, created_at FROM saved_ayats WHERE user_id = ? ORDER BY created_at DESC, id DESC;",
            [userId]
        );
        return result as SavedAyatRow[];
    }

    static async save(db: MysqlPoolClient, userId: number, surahId: number, ayatNumber: number): Promise<void> {
        await db.execute(
            "INSERT IGNORE INTO saved_ayats (user_id, surah_id, ayat_number) VALUES (?, ?, ?);",
            [userId, surahId, ayatNumber]
        );
    }

    static async remove(db: MysqlPoolClient, userId: number, surahId: number, ayatNumber: number): Promise<boolean> {
        const affected = await db.execute(
            "DELETE FROM saved_ayats WHERE user_id = ? AND surah_id = ? AND ayat_number = ?;",
            [userId, surahId, ayatNumber]
        );
        return affected != null && affected > 0;
    }
}

export { type SavedAyatRow, SavedAyatRepo };
