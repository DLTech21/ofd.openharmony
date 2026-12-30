import { common } from '@kit.AbilityKit';
import { picker } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { readOFD, verifyOFD, drawPage, countPages } from 'ofdlibrary'
import { hilog } from '@kit.PerformanceAnalysisKit';
import fs from '@ohos.file.fs';
import zlib from '@ohos.zlib';

const DOMAIN = 0x0000;

@Entry
@Component
struct Index {
  private context = getContext(this) as common.UIAbilityContext
  @State message: string = '选择OFD';
  @State myMap: Map<string, string> = new Map([
    ["宋体", this.context.filesDir + '/simsun.ttf'],
    ["simsun", this.context.filesDir + '/simsun.ttf'],
    ["楷体", this.context.filesDir + '/simkai.ttf'],
    ["simsun", this.context.filesDir + '/simkai.ttf'],
    ["kaiti", this.context.filesDir + '/simkai.ttf'],
    ["kaiti_gb2312", this.context.filesDir + '/simkai.ttf'],
    ["楷体_gb2312", this.context.filesDir + '/simkai.ttf'],
    ["courier new", this.context.filesDir + '/cour.ttf'],
    ["仿宋", this.context.filesDir + '/SIMFANG.ttf'],
    ["仿宋_gb2312", this.context.filesDir + '/SIMFANG.ttf'],
    ["小标宋体", this.context.filesDir + '/fzxbst.ttf'],
    ["方正小标宋简体", this.context.filesDir + '/fzxbst.ttf'],
    ["latha", this.context.filesDir + '/Latha.ttf'],
    ["tahoma", this.context.filesDir + '/Tahoma.ttf'],
    ["times new roman", this.context.filesDir + '/times.ttf'],
    ["timesnewromanpsmt", this.context.filesDir + '/times.ttf'],
    ["arial", this.context.filesDir + '/arial.ttf'],
    ["calibri", this.context.filesDir + '/calibri.ttf'],
    ["symbol", this.context.filesDir + '/symbol.ttf'],
    ["stcaiyun", this.context.filesDir + '/STCAIYUN.ttf'],
    ["mongolian baiti", this.context.filesDir + '/monbaiti.ttf'],
    ["wingdings", this.context.filesDir + '/wingding.ttf'],
  ]);
  @State imagePath: string = "";
  @State currentIndex: number = 0;
  @State totalPages: number = 0;

  private fontsReady: Promise<void> = Promise.resolve()

  aboutToAppear(): void {
    this.fontsReady = this.copy().catch((err: Error) => {
      console.error('Font setup failed: ' + err.message)
    })
  }

  previousImage() {
    if (this.currentIndex > 0) {
      this.currentIndex--;
      let ret = drawPage(this.currentIndex, this.context.filesDir, this.myMap)
      if (ret == 1) {
        this.imagePath = "file://" + this.context.filesDir + "/page" + this.currentIndex + ".png"
      }
    }
  }

  nextImage() {
    if (this.currentIndex < this.totalPages - 1) {
      this.currentIndex++;
      let ret = drawPage(this.currentIndex, this.context.filesDir, this.myMap)
      if (ret == 1) {
        this.imagePath = "file://" + this.context.filesDir + "/page" + this.currentIndex + ".png"
      }
    }
  }

  build() {
    Column({}) {
      Column() {
        Text(this.message)
          .id('HelloWorld')
          .fontSize($r('app.float.page_text_font_size'))
          .fontWeight(FontWeight.Bold)
          .alignRules({
            center: { anchor: '__container__', align: VerticalAlign.Center },
            middle: { anchor: '__container__', align: HorizontalAlign.Center }
          })
          .onClick(() => {
            let documentSelectOptions = new picker.DocumentSelectOptions();
            documentSelectOptions.selectMode = picker.DocumentSelectMode.FILE
            documentSelectOptions.fileSuffixFilters = ['ofd']
            let documentPicker = new picker.DocumentViewPicker(this.context);
            documentPicker.select(documentSelectOptions).then(async (documentSelectResult: Array<string>) => {
              await this.fontsReady
              let ret = readOFD(documentSelectResult[0])
              if (ret == 0) {
                this.totalPages = countPages()
                ret = drawPage(this.currentIndex, this.context.filesDir, this.myMap)
                if (ret == 1) {
                  this.imagePath = "file://" + this.context.filesDir + "/page" + this.currentIndex + ".png"
                }
              }
            }).catch((err: BusinessError) => {
              console.error('DocumentViewPicker.select failed with err: ' + JSON.stringify(err));
            });
          })
      }.width('100%').height(60)

      Column() {
        // 图片展示
        Image(this.imagePath)
          .width('100%')
          .height('auto')
          .objectFit(ImageFit.Contain);

        if (this.totalPages > 0) {
          Row() {
            Button('上一页')
              .enabled(this.currentIndex != 0)
              .onClick(() => this.previousImage());

            Button('下一页')
              .enabled(this.currentIndex != this.totalPages - 1)
              .onClick(() => this.nextImage());
          }
        }
      }

    }

  }

  private async copy(): Promise<void> {
    const filePath: string = this.context.tempDir + "/font.zip"
    const manager = this.context.resourceManager
    const data = await manager.getRawFd("font.zip")
    try {
      const dest: fs.File = await fs.open(filePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC)
      try {
        const buf: ArrayBuffer = new ArrayBuffer(256 * 1024)
        let off: number = 0
        while (off < data.length) {
          const len: number = await fs.read(data.fd, buf, {
            offset: data.offset + off,
            length: Math.min(buf.byteLength, data.length - off)
          })
          if (len === 0) {
            throw new Error("Unexpected end of font.zip")
          }
          let written: number = 0
          while (written < len) {
            const chunk: ArrayBuffer = written === 0 ? buf : buf.slice(written, len)
            const count: number = await fs.write(dest.fd, chunk, { offset: off + written, length: len - written })
            if (count === 0) {
              throw new Error("Failed to write font.zip")
            }
            written += count
          }
          off += len
        }
      } finally {
        await fs.close(dest.fd)
      }
    } finally {
      await manager.closeRawFd("font.zip")
    }
    await zlib.decompressFile(filePath, this.context.filesDir)
  }
}
