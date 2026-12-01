import type { MysqlClient, MysqlPoolClient } from "@db/mysql";

type PlaylistRow = {
    id: number,
    user_id: number,
    name: string,
    description: string | null,
    cover_url: string | null,
    created_at: Date,
    item_count?: number
};

type PlaylistItemRow = {
    id: number,
    playlist_id: number,
    surah_id: number,
    created_at: Date
};

class PlaylistRepo {
    static async createTables(db: MysqlClient): Promise<void> {
        await db.execute(`CREATE TABLE IF NOT EXISTS playlists (
            id INT PRIMARY KEY AUTO_INCREMENT,
            user_id INT NOT NULL,
            name VARCHAR(100) NOT NULL,
            description VARCHAR(255) DEFAULT NULL,
            cover_url VARCHAR(500) DEFAULT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

            CONSTRAINT fk_playlists_user
            FOREIGN KEY (user_id) REFERENCES users(id)
            ON DELETE CASCADE
            ON UPDATE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;`);

        await db.execute(`CREATE TABLE IF NOT EXISTS playlist_items (
            id INT PRIMARY KEY AUTO_INCREMENT,
            playlist_id INT NOT NULL,
            surah_id INT NOT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

            UNIQUE KEY uk_playlist_surah (playlist_id, surah_id),

            CONSTRAINT fk_playlist_items_playlist
            FOREIGN KEY (playlist_id) REFERENCES playlists(id)
            ON DELETE CASCADE
            ON UPDATE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;`);
    }

    static async dropTables(db: MysqlClient): Promise<void> {
        await db.execute("DROP TABLE IF EXISTS playlist_items;");
        await db.execute("DROP TABLE IF EXISTS playlists;");
    }

    static async listByUser(db: MysqlPoolClient, userId: number): Promise<PlaylistRow[]> {
        const result = await db.query(
            `SELECT p.id, p.user_id, p.name, p.description, p.cover_url, p.created_at, COUNT(pi.id) AS item_count
             FROM playlists p
             LEFT JOIN playlist_items pi ON pi.playlist_id = p.id
             WHERE p.user_id = ?
             GROUP BY p.id
             ORDER BY p.created_at DESC, p.id DESC;`,
            [userId]
        );
        return result as PlaylistRow[];
    }

    static async createPlaylist(
        db: MysqlPoolClient,
        userId: number,
        name: string,
        description: string | null,
        coverUrl: string | null = null
    ): Promise<PlaylistRow | null> {
        const affected = await db.execute(
            "INSERT INTO playlists (user_id, name, description, cover_url) VALUES (?, ?, ?, ?);",
            [userId, name, description, coverUrl]
        );
        if (!affected) {
            return null;
        }
        const created = await db.queryOne(
            "SELECT id, user_id, name, description, cover_url, created_at FROM playlists WHERE user_id = ? ORDER BY id DESC LIMIT 1;",
            [userId]
        );
        if (!created) {
            return null;
        }
        return { ...(created as PlaylistRow), item_count: 0 };
    }

    static async updatePlaylist(
        db: MysqlPoolClient,
        playlistId: number,
        userId: number,
        name: string,
        description: string | null,
        coverUrl: string | null
    ): Promise<PlaylistRow | null> {
        const affected = await db.execute(
            "UPDATE playlists SET name = ?, description = ?, cover_url = ? WHERE id = ? AND user_id = ?;",
            [name, description, coverUrl, playlistId, userId]
        );
        if (!affected) {
            return null;
        }
        const updated = await db.queryOne(
            `SELECT p.id, p.user_id, p.name, p.description, p.cover_url, p.created_at, COUNT(pi.id) AS item_count
             FROM playlists p
             LEFT JOIN playlist_items pi ON pi.playlist_id = p.id
             WHERE p.id = ? AND p.user_id = ?
             GROUP BY p.id;`,
            [playlistId, userId]
        );
        if (!updated) {
            return null;
        }
        return updated as PlaylistRow;
    }

    static async isOwnedByUser(db: MysqlPoolClient, playlistId: number, userId: number): Promise<boolean> {
        const row = await db.queryOne(
            "SELECT id FROM playlists WHERE id = ? AND user_id = ?;",
            [playlistId, userId]
        );
        return row != null;
    }

    static async deletePlaylist(db: MysqlPoolClient, playlistId: number, userId: number): Promise<boolean> {
        const affected = await db.execute(
            "DELETE FROM playlists WHERE id = ? AND user_id = ?;",
            [playlistId, userId]
        );
        return affected != null && affected > 0;
    }

    static async listItems(db: MysqlPoolClient, playlistId: number): Promise<PlaylistItemRow[]> {
        const result = await db.query(
            "SELECT id, playlist_id, surah_id, created_at FROM playlist_items WHERE playlist_id = ? ORDER BY created_at ASC, id ASC;",
            [playlistId]
        );
        return result as PlaylistItemRow[];
    }

    static async addItem(db: MysqlPoolClient, playlistId: number, surahId: number): Promise<void> {
        await db.execute(
            "INSERT IGNORE INTO playlist_items (playlist_id, surah_id) VALUES (?, ?);",
            [playlistId, surahId]
        );
    }

    static async removeItem(db: MysqlPoolClient, playlistId: number, surahId: number): Promise<boolean> {
        const affected = await db.execute(
            "DELETE FROM playlist_items WHERE playlist_id = ? AND surah_id = ?;",
            [playlistId, surahId]
        );
        return affected != null && affected > 0;
    }
}

export { type PlaylistRow, type PlaylistItemRow, PlaylistRepo };
