/*
 * Copyright (c) 2021 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 * Version: lite wearable 5.0.2.306 (diringkas untuk K-Maps: tanpa log konsol,
 * File, dan PeerDeviceClient yang tidak dipakai)
 * Description: wearEngine SDK
 */

import wearengine from "@system.wearengine";

var WearEngineConst = {
  DELAY_FILEAPP_VALUE: "internal://app/", // Default file storage path of third-party apps
  DEFAULT_EMPTY_VALUE: "", // Default empty string
};
var ErrorCode = {
  MSG_ERROR_SEND_FAIL: 206, // Failed to send the message
  MSG_ERROR_SEND_SUCCESS: 207, // The message is sent successfully
  MSG_ERROR_CODE_VERSION_TOO_LOW: 208 // The wearEngine version of the watch is too early
};
var MessageType = {
  MESSAGE_TYPE_DATA: 0, // Text Messages
  MESSAGE_TYPE_FILE: 1, // File Messages
  MESSAGE_TYPE_OFFLINE_MSG: 2 // Offline Messages
};

var WEARENGINE_SERVICE_VISION_302 = 302;
var WEARENGINE_SERVICE_VISION_303 = 303;
var WEARENGINE_SERVICE_VISION_401 = 401;
var WEARENGINE_SDK_VERSION = "3";
var FILE_PUNLIC_PATH_INTERCETPED = 15;
var DEFAULT_EMPTY_FINGERPRINT = " ";
var isTransferring = false;

var P2pClient = (function() {
  var peerPkgName;
  var peerFingerPrint;
  var version;

  function P2pClient() {
    try {
      var jsSdk = this;
      var getVersionCallBack = function(data) {
        if (data) {
          var versionArray = data.split(".");
          jsSdk.version = versionArray[versionArray.length - 1];
        } else {
          jsSdk.version = 0;
        }
      };
      wearengine.getWearEngineVersion({
        complete: getVersionCallBack,
        sdkVersion: WEARENGINE_SDK_VERSION
      });
    } catch (error) {
      jsSdk.version = 0;
    }
  }
  /**
   * Set the package name of the phone app
   * peerPkgName: string
   */
  P2pClient.prototype.setPeerPkgName = function(peerPkgName) {
    var successCallBack = function() {
    };
    var failCallBack = function() {
    };
    this.peerPkgName = peerPkgName;
    if (this.version < WEARENGINE_SERVICE_VISION_303) {
      return;
    }
    wearengine.setPackageName({
      appName: peerPkgName,
      complete: successCallBack,
      fail: failCallBack
    });
  };
  /**
   * Set the app fingerprint information on the phone
   * fingerPrint: string
   */
  P2pClient.prototype.setPeerFingerPrint = function(fingerPrint) {
    if (this.version < WEARENGINE_SERVICE_VISION_302) {
      var obj = {
        data: "ERROR_CODE_VERSION_TOO_LOW",
        code: ErrorCode.MSG_ERROR_CODE_VERSION_TOO_LOW
      };
      return obj;
    }
    if (isEmpty(fingerPrint)) {
      fingerPrint = DEFAULT_EMPTY_FINGERPRINT;
    }
    this.peerFingerPrint = fingerPrint;
    var successCallBack = function() {
    };
    var failCallBack = function() {
    };
    wearengine.setFingerprint({
      appName: this.peerPkgName,
      appCert: fingerPrint,
      complete: successCallBack,
      fail: failCallBack
    });
  };
  /**
   * Register message listener
   * receiver：object:onSuccess(),onFailure(),onReceiveMessage(message)
   */
  P2pClient.prototype.registerReceiver = function(receiver) {
    if (!receiver) {
      receiver.onReceiveMessage(
        {
          isFileType: false,
          message: "receiver is null",
        }
      );
      return;
    }
    if (this.version > WEARENGINE_SERVICE_VISION_302) {
      if (isEmpty(this.peerPkgName)) {
        receiver.onFailure();
        return;
      }
      var setPeerPkgNameSuccessCallBack = function() {
      };
      var setPeerPkgNameFailCallBack = function() {
        return;
      };
      wearengine.setPackageName({
        appName: this.peerPkgName,
        complete: setPeerPkgNameSuccessCallBack,
        fail: setPeerPkgNameFailCallBack
      });
    }
    if (isEmpty(this.peerFingerPrint)) {
      receiver.onFailure();
      return;
    }
    var successCallBack = function(data) {
      if (data) {
        if (data.isRegister) {
          receiver.onSuccess();
        } else if (data.isFileType){
          var fileObj = {
            isFileType: true,
            name: data.file,
            mode: "",
            mode2: ""
          };
          receiver.onReceiveMessage(fileObj);
        } else {
          receiver.onReceiveMessage(data.message);
        }
      } else {
        receiver.onSuccess();
      }
    };
    if (this.version >= WEARENGINE_SERVICE_VISION_401) {
      wearengine.unsubscribeMsg();
      wearengine.subscribeMsg({
        success: successCallBack,
        fail: receiver.onFailure
      });
    } else {
      FeatureAbility.subscribeMsg({
        success: successCallBack,
        fail: receiver.onFailure
      });
    }
  };
  /**
   * Send messages
   * message: Message
   * sendCallback: object:onSuccess(),onFailure(),onSendResult(resultCode),onSendProgress(count)
   * resultCode: SUCCESS 207, FAILURE 206
   */
  P2pClient.prototype.send = function(message, sendCallback) {
    if (!message || !sendCallback) {
      return;
    }

    var failCode = {
        data: "peerPkgName or peerFingerPrint empty",
        code: ErrorCode.MSG_ERROR_SEND_FAIL
    };
    if (isEmpty(this.peerPkgName) || isEmpty(this.peerFingerPrint)) {
        sendCallback.onFailure();
        sendCallback.onSendResult(failCode);
        return;
    }

    if (message.getType() == MessageType.MESSAGE_TYPE_DATA) {
      var successCallBack = function() {
        var successCode = {
          data: "ERROR_CODE_COMM_SUCCESS",
          code: ErrorCode.MSG_ERROR_SEND_SUCCESS
        };
        sendCallback.onSuccess();
        sendCallback.onSendResult(successCode);
        sendCallback.onSendProgress(100 + "%");
      };

      var failCallBack = function(errorMessage, code) {
        var failCode = {
          data: errorMessage,
          code: ErrorCode.MSG_ERROR_SEND_FAIL
        };
        sendCallback.onFailure();
        sendCallback.onSendResult(failCode);
        sendCallback.onSendProgress(0 + "%");
      };
      if (this.version >= WEARENGINE_SERVICE_VISION_401) {
        wearengine.sendMsg({
          deviceId: "remote",
          bundleName: this.peerPkgName,
          abilityName: "",
          message: message.getData(),
          success: successCallBack,
          fail: failCallBack
        });
      } else {
        FeatureAbility.sendMsg({
          deviceId: "remote",
          bundleName: this.peerPkgName,
          abilityName: "",
          message: message.getData(),
          success: successCallBack,
          fail: failCallBack
        });
      }
    } else {
      if (this.version < WEARENGINE_SERVICE_VISION_302) {
        var obj = {
          data: "ERROR_CODE_VERSION_TOO_LOW",
          code: ErrorCode.MSG_ERROR_CODE_VERSION_TOO_LOW
        };
        sendCallback.onFailure();
        sendCallback.onSendResult(obj);
        return;
      }

      var fileName = message.getFile().name;
      // Service version earlier than 303 does not support the internal://app/ directory
      if (this.version < WEARENGINE_SERVICE_VISION_303) {
        var TempPath = fileName.substring(0, FILE_PUNLIC_PATH_INTERCETPED);
        if (TempPath == WearEngineConst.DELAY_FILEAPP_VALUE) {
          var obj = {
            data: "ERROR_CODE_VERSION_TOO_LOW",
            code: ErrorCode.MSG_ERROR_CODE_VERSION_TOO_LOW
          };
          sendCallback.onFailure();
          sendCallback.onSendResult(obj);
          return;
        }
      }
      var successCallBack = function() {
        var successCode = {
          data: "ERROR_CODE_COMM_SUCCESS",
          code: ErrorCode.MSG_ERROR_SEND_SUCCESS
        };
        sendCallback.onSuccess();
        sendCallback.onSendResult(successCode);
        isTransferring = false;
      };

      var failCallBack = function(errorMessage, code) {
        var failCode = {
          data: errorMessage,
          code: ErrorCode.MSG_ERROR_SEND_FAIL
        };
        sendCallback.onFailure();
        sendCallback.onSendResult(failCode);
        isTransferring = false;
      };
      if (isTransferring) {
        failCallBack();
        return;
      }
      isTransferring = true;

      var progressCallBack = function(data) {
        sendCallback.onSendProgress(data.progressNum + "%");
      };

      wearengine.uploadFile({
        fileName: fileName,
        filePath: this.peerPkgName,
        peerPackageName: this.peerPkgName,
        success: successCallBack,
        fail: failCallBack,
        progress: progressCallBack
      });
    }
  };
  /**
   * Deregister message listener
   * receiver: onSuccess()
   */
  P2pClient.prototype.unregisterReceiver = function(receiver) {
    if (this.version >= WEARENGINE_SERVICE_VISION_401) {
      wearengine.unsubscribeMsg();
    } else {
      FeatureAbility.unsubscribeMsg();
    }
    receiver.onSuccess();
  };
  /**
   * Check whether the parameter is empty
   * parameter: string
   */
  function isEmpty(parameter) {
    return parameter == "undefined" || parameter == null || parameter == "" || parameter == " ";
  }
  return P2pClient;
})();

var Builder = (function() {
  var messageInfo;

  function Builder() {}

  Builder.prototype.setDescription = function(description) {
      this.messageInfo = description;
      this.messageType = MessageType.MESSAGE_TYPE_DATA;
  };
  /**
   * Set the message information (either of the two formats)
   * data: ArrayBuffer
   * data: File（Not supported currently）
   */
  Builder.prototype.setPayload = function(data) {
      if (!data) {
          return;
      }
      if (typeof data == "object" && data.name) {
          this.messageType = MessageType.MESSAGE_TYPE_FILE;
          return this.setFilePlayload(data);
      } else {
          this.messageType = MessageType.MESSAGE_TYPE_DATA;
          return this.setBufferPlayload(data);
      }
  };
  Builder.prototype.setBufferPlayload = function(data) {
      this.messageInfo = String.fromCharCode.apply(null, new Uint16Array(data));
  };
  Builder.prototype.setFilePlayload = function(data) {
      this.messageInfo = JSON.stringify(data);
  };
  return Builder;
})();

var Message = (function() {
  var builder = new Builder();

  function Message() {}

  Message.prototype.describeContents = function() {
    return this.builder.messageInfo;
  };
  /**
   * Get information during transmission
   */
  Message.prototype.getData = function() {
    return this.builder.messageInfo;
  };
  Message.prototype.getDescription = function() {
    return this.builder.messageInfo;
  };
  /**
   * Get File Information
   */
  Message.prototype.getFile = function() {
    if (this.builder.messageType == MessageType.MESSAGE_TYPE_FILE) {
        return JSON.parse(this.builder.messageInfo);
    }
    return null;
  };
  /**
   * Get the transmission data type
   * 0 string
   * 1 File
   */
  Message.prototype.getType = function() {
      return this.builder.messageType;
  };
  return Message;
})();


export { P2pClient, Message, Builder };
