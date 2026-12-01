const UPLOAD_DIR = "uploads";
const MAX_UPLOAD_BYTES = 5 * 1024 * 1024; // 5 MB

const MIME_BY_EXT: Record<string, string> = {
    "jpg": "image/jpeg",
    "jpeg": "image/jpeg",
    "png": "image/png",
    "webp": "image/webp",
    "gif": "image/gif"
};

const EXT_BY_MIME: Record<string, string> = {
    "image/jpeg": "jpg",
    "image/jpg": "jpg",
    "image/png": "png",
    "image/webp": "webp",
    "image/gif": "gif"
};

class UploadStorage {
    static async ensureDir(): Promise<void> {
        try {
            const info = await Deno.stat(UPLOAD_DIR);
            if (!info.isDirectory) {
                throw new Error(`${UPLOAD_DIR} is not a directory`);
            }
        } catch (e) {
            if (e instanceof Deno.errors.NotFound) {
                await Deno.mkdir(UPLOAD_DIR, { recursive: true });
            } else {
                throw e;
            }
        }
    }

    static resolveExtension(filename: string, mimeType: string): string | null {
        const lowerMime = mimeType.toLowerCase().trim();
        if (lowerMime in EXT_BY_MIME) {
            return EXT_BY_MIME[lowerMime];
        }
        const dotIdx = filename.lastIndexOf(".");
        if (dotIdx != -1) {
            const ext = filename.substring(dotIdx + 1).toLowerCase().trim();
            if (ext in MIME_BY_EXT) {
                return ext;
            }
        }
        return null;
    }

    static async saveCoverImage(bytes: Uint8Array, ext: string): Promise<string> {
        if (bytes.byteLength == 0 || bytes.byteLength > MAX_UPLOAD_BYTES) {
            throw new Error("Invalid file size");
        }
        await UploadStorage.ensureDir();
        const filename = `${crypto.randomUUID()}.${ext}`;
        const path = `${UPLOAD_DIR}/${filename}`;
        await Deno.writeFile(path, bytes);
        return `/uploads/${filename}`;
    }

    static validateAndResolvePath(filename: string): { path: string, contentType: string } | null {
        if (!/^[a-zA-Z0-9_-]+\.(jpg|jpeg|png|webp|gif)$/i.test(filename)) {
            return null;
        }
        const dotIdx = filename.lastIndexOf(".");
        const ext = filename.substring(dotIdx + 1).toLowerCase();
        const contentType = MIME_BY_EXT[ext];
        if (!contentType) {
            return null;
        }
        return {
            path: `${UPLOAD_DIR}/${filename}`,
            contentType
        };
    }
}

export { MAX_UPLOAD_BYTES, UploadStorage };
