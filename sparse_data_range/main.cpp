#include <iostream>
#include <system_error>
#include <errno.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/stat.h>

using namespace std;

static void usage(const char *argv0)
{
    cerr << "Usage: " << argv0 << " <path>" << endl;
    exit(1);
}

int main(int argc, char *argv[])
{
    if (argc < 2) {
        usage(argv[0]);
    }

    int fd = open(argv[1], O_EXCL | O_RDONLY);
    if (fd < 0) {
        error_code ec(errno, system_category());
        cerr << "Failed to open, path=" << argv[1]
            << ", err=" << ec.value() << ", " << ec.message() << endl;
        return 1;
    }

    struct stat st;
    if (fstat(fd, &st) < 0) {
        error_code ec(errno, system_category());
        cerr << "Failed to stat, path=" << argv[1]
            << ", err=" << ec.value() << ", " << ec.message() << endl;
        return 1;
    }

    off_t off = 0;
    while (true) {
        auto data_off = lseek(fd, off, SEEK_DATA);
        if (data_off < 0) {
            error_code ec(errno, system_category());
            auto hole_off = lseek(fd, off, SEEK_HOLE);
            if (hole_off == off) {
                cout << "found data range off=" << st.st_size << ", len=0" << endl;
                break;
            }

            cerr << "Failed to seek data, path=" << argv[1]
                << ", off=" << off
                << ", err=" << ec.value() << ", " << ec.message() << endl;
            break;
        }

        off = data_off;
        auto hole_off = lseek(fd, off, SEEK_HOLE);
        if (hole_off < 0) {
            error_code ec(errno, system_category());
            cerr << "Failed to seek hole, path=" << argv[1]
                << ", off=" << off
                << ", err=" << ec.value() << ", " << ec.message() << endl;
            break;
        }

        cout << "Found data range, off=" << off << ", len=" << (hole_off - off) << endl;
        off = hole_off;
        if (off >= st.st_size) {
            break;
        }
    }

    if (off > st.st_size) {
        cerr << "WARN: off=" << off << " greater than size=" << st.st_size << endl;
    }

    return 0;
}