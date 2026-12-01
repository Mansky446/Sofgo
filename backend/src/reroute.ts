import { router } from "./routes/holder.ts";
import "./routes/surah.ts";
import "./routes/ayat.ts";
import "./routes/user.ts";
import "./routes/playlist.ts";
import "./routes/saved_ayat.ts";
import "./routes/ibadah.ts";

async function main() {
    try {
        await router.writeInto("src/routes/route.ts", `
            import { MAX_SURAH, SurahRepo } from "../models/surah.ts";
            import { MAX_AYAT, AyatRepo } from "../models/ayat.ts";
            import { getCachePath } from "../models/cache.ts";
            import { UserRepo } from "../models/user.ts";
            import { PlaylistRepo } from "../models/playlist.ts";
            import { MAX_UPLOAD_BYTES, UploadStorage } from "../models/upload.ts";
            import { SavedAyatRepo } from "../models/saved_ayat.ts";
            import { IbadahCache } from "../models/ibadah_cache.ts";
        `);
    } catch (e) {
        if (e instanceof Error) {
            console.error(`Rerouting error: ${e.message}`);
        }
        return;
    }
    console.log("Rerouting success");
}

main();
